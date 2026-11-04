#!/usr/bin/env python3
"""
uq-migrate - move a QBCore server to UniqCore.

Commands
  scan     Scan a server folder: which resources run as-is, which need attention.
           Optional HTML / JSON report.
  cfg      Rewrite server.cfg (qb-core -> uq-core, [qb] -> [uq], adds qbx_core on request).
  db       Compare a mysqldump (.sql) with the UniqCore schema, write a safe migration
           script, report old "qb-" resource names stored in your data.
  convert  Convert selected resources to native UniqCore naming (wraps uq-convert.py).

Nothing is changed unless you pass --write / --rewrite / --apply. Every write keeps a backup.
No third-party Python packages are needed.

Examples
  python tools/uq-migrate.py scan   /srv/fxserver --html report.html
  python tools/uq-migrate.py cfg    /srv/fxserver/server.cfg --add-qbx
  python tools/uq-migrate.py cfg    /srv/fxserver/server.cfg --add-qbx --write
  python tools/uq-migrate.py db     backup.sql --out migration/
  python tools/uq-migrate.py convert /srv/fxserver/resources --only cool-script --dry-run
"""
import argparse
import datetime
import difflib
import html
import importlib.util
import json
import os
import re
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
UQ_DIR = os.path.join(REPO, "resources", "[uq]")
INSTALL_SQL = os.path.join(REPO, "sql", "install.sql")

CODE_EXT = {".lua", ".js", ".ts", ".html", ".json", ".cfg"}
SKIP_DIRS = {".git", "node_modules", "stream", "images", "img", "sounds", "audio"}
MAX_FILE = 2_000_000

# Events the core handles AND emits itself (see OUTWARD in uq-core/shared/compat.lua). Scripts may LISTEN
# to them under the QBCore: name, but a script that TRIGGERS them does not reach the core handler.
# Server:OnPlayerLoaded is what multicharacter / spawn scripts trigger; the core does not accept it under
# the QBCore: name (the supported flow is uq-multicharacter / uq-spawn).
TRIGGER_RISK = {
    "Client:OnPlayerLoaded", "Client:OnPlayerUnload", "Client:OnPlayerUpdated",
    "Server:OnPlayerUpdated", "Client:OnSharedUpdate", "Client:OnSharedUpdateMultiple",
    "Client:PvpHasToggled", "Client:VehicleInfo", "Server:OnPlayerLoaded",
}
TRIGGER_FN = re.compile(r"Trigger(Server|Client)?Event\s*\(")


# ----------------------------------------------------------------------------- helpers
def uq_resources():
    if os.path.isdir(UQ_DIR):
        return {d for d in os.listdir(UQ_DIR) if d.startswith("uq-")}
    return set()


def qb_to_uq(name, known):
    if name.startswith("qb-"):
        cand = "uq-" + name[3:]
        if cand in known:
            return cand
    return None


def bridge_exports():
    out = {"server": set(), "client": set()}
    for side, rel in (("server", "server/main.lua"), ("client", "client/main.lua")):
        p = os.path.join(UQ_DIR, "qbx_core", rel)
        if os.path.isfile(p):
            txt = open(p, encoding="utf-8", errors="ignore").read()
            out[side] = set(re.findall(r"(?<![\w.])exports\(\s*['\"](\w+)['\"]", txt))
    return out


def read_text(path):
    try:
        if os.path.getsize(path) > MAX_FILE:
            return None
        return open(path, encoding="utf-8", errors="ignore").read()
    except OSError:
        return None


def backup(path):
    stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    dst = f"{path}.bak-{stamp}"
    shutil.copy2(path, dst)
    return dst


def find_resources(root):
    found = []
    for d, dirs, files in os.walk(root):
        dirs[:] = [x for x in dirs if x not in {".git", "node_modules"}]
        if "fxmanifest.lua" in files or "__resource.lua" in files:
            found.append(d)
            dirs[:] = []  # do not descend into a resource
    return sorted(found)


# ----------------------------------------------------------------------------- scan
SEV = {"info": 0, "warn": 1, "error": 2}


def scan_resource(path, known, bridge):
    name = os.path.basename(path)
    issues = []

    def add(sev, code, msg, file, line):
        issues.append({"sev": sev, "code": code, "msg": msg,
                       "file": os.path.relpath(file, path).replace("\\", "/"), "line": line})

    equivalent = qb_to_uq(name, known)
    kind = "third-party"
    if name.startswith("qb-"):
        kind = "official-qb" if equivalent else "qb-named"
    elif name in known or name == "qbx_core":
        kind = "uniqcore"
    elif name in ("ox_inventory", "ox_lib", "oxmysql"):
        kind = "library"

    for d, dirs, files in os.walk(path):
        dirs[:] = [x for x in dirs if x not in SKIP_DIRS]
        for f in files:
            if os.path.splitext(f)[1].lower() not in CODE_EXT:
                continue
            fp = os.path.join(d, f)
            txt = read_text(fp)
            if txt is None:
                continue
            for i, line in enumerate(txt.splitlines(), 1):
                s = line.strip()
                if s.startswith("--") or s.startswith("//"):
                    continue

                for m in re.finditer(r"exports\[\s*['\"](qb-[\w-]+)['\"]\s*\]", line):
                    dep = m.group(1)
                    if dep == "qb-core" or qb_to_uq(dep, known):
                        continue
                    add("error", "MISSING_QB_DEP",
                        f"uses exports['{dep}'] - UniqCore has no uq-{dep[3:]} resource", fp, i)

                if TRIGGER_FN.search(line):
                    for m in re.finditer(r"['\"]QBCore:([\w:]+)['\"]", line):
                        if m.group(1) in TRIGGER_RISK:
                            add("warn", "TRIGGERS_CORE_EVENT",
                                f"triggers QBCore:{m.group(1)} - the core only accepts it under UQCore: "
                                f"(multicharacter / spawn replacement? use uq-multicharacter / uq-spawn, "
                                f"or run convert)", fp, i)

                if re.search(r"https?://qb-[\w-]+", line):
                    add("warn", "NUI_URL", "hard-coded NUI URL to a qb-* resource (run convert)", fp, i)

                if re.search(r"exports(\.ox_inventory|\[\s*['\"]ox_inventory['\"]\s*\])", line) or (
                        f == "fxmanifest.lua" and "ox_inventory" in line):
                    add("warn", "OX_INVENTORY",
                        "needs ox_inventory - UniqCore ships uq-inventory, ox_inventory is not bridged", fp, i)

                for m in re.finditer(r"exports(?:\.qbx_core|\[\s*['\"]qbx_core['\"]\s*\])\s*:\s*(\w+)\s*\(", line):
                    fn = m.group(1)
                    side = "client" if f.lower().startswith("client") or "/client/" in fp.replace("\\", "/") else "server"
                    if bridge[side] and fn not in bridge[side] and fn not in bridge["server"]:
                        add("warn", "QBX_EXPORT_MISSING",
                            f"exports.qbx_core:{fn} is not provided by the qbx_core bridge", fp, i)

    # de-duplicate identical code+file (keep first line, count)
    merged, seen = [], {}
    for it in issues:
        key = (it["code"], it["file"], it["msg"])
        if key in seen:
            seen[key]["count"] += 1
            continue
        it["count"] = 1
        seen[key] = it
        merged.append(it)

    worst = max((SEV[i["sev"]] for i in merged), default=-1)
    if kind == "official-qb":
        status, note = "replace", f"use {equivalent} (already in UniqCore)"
    elif kind == "uniqcore":
        status, note = "ok", "native UniqCore resource"
    elif kind == "library":
        status, note = "ok", "library"
    elif worst >= 2:
        status, note = "broken", "uses something UniqCore does not provide"
    elif worst == 1:
        status, note = "attention", "works with the bridge, but check the warnings"
    else:
        status, note = "ok", "runs through the compatibility layer"
    return {"name": name, "path": path, "kind": kind, "status": status, "note": note,
            "equivalent": equivalent, "issues": merged}


def cmd_scan(a):
    root = a.path
    if not os.path.isdir(root):
        sys.exit(f"Not a directory: {root}")
    known, bridge = uq_resources(), bridge_exports()
    results = [scan_resource(p, known, bridge) for p in find_resources(root)]
    if not results:
        sys.exit("No resources found (looked for fxmanifest.lua / __resource.lua).")

    order = {"broken": 0, "attention": 1, "replace": 2, "ok": 3}
    results.sort(key=lambda r: (order[r["status"]], r["name"]))
    counts = {k: sum(1 for r in results if r["status"] == k) for k in order}

    icon = {"broken": "[X]", "attention": "[!]", "replace": "[>]", "ok": "[ok]"}
    print(f"\nUniqCore migration scan: {root}")
    print(f"{len(results)} resources | ok {counts['ok']} | replace {counts['replace']} | "
          f"attention {counts['attention']} | broken {counts['broken']}\n")
    for r in results:
        if r["status"] == "ok" and not a.all:
            continue
        print(f"{icon[r['status']]:5} {r['name']:34} {r['note']}")
        for it in r["issues"][: a.max_issues]:
            extra = f" (x{it['count']})" if it["count"] > 1 else ""
            print(f"        {it['sev'].upper():5} {it['file']}:{it['line']}  {it['msg']}{extra}")
        if len(r["issues"]) > a.max_issues:
            print(f"        ... {len(r['issues']) - a.max_issues} more (see --json / --html)")
    if not a.all and counts["ok"]:
        print(f"\n({counts['ok']} resources are fine, use --all to list them)")

    if a.json:
        json.dump({"root": root, "counts": counts, "resources": results},
                  open(a.json, "w", encoding="utf-8"), indent=2)
        print(f"\nJSON report: {a.json}")
    if a.html:
        write_html(a.html, root, counts, results)
        print(f"HTML report: {a.html}")
    return 1 if counts["broken"] else 0


def write_html(path, root, counts, results):
    e = html.escape
    rows = []
    for r in results:
        iss = "".join(
            f"<li class='{i['sev']}'><code>{e(i['file'])}:{i['line']}</code> {e(i['msg'])}"
            f"{' (x%d)' % i['count'] if i['count'] > 1 else ''}</li>" for i in r["issues"])
        rows.append(
            f"<details class='{r['status']}'><summary><span class='pill {r['status']}'>{r['status']}</span>"
            f"<b>{e(r['name'])}</b><span class='note'>{e(r['note'])}</span></summary>"
            f"{'<ul>' + iss + '</ul>' if iss else '<p class=\"none\">No findings.</p>'}</details>")
    doc = f"""<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>UniqCore migration report</title>
<style>
:root{{--bg:#fff;--fg:#14181f;--mut:#667085;--card:#f6f7f9;--bd:#e3e6ea;--ok:#12805c;--replace:#2563eb;--attention:#b45309;--broken:#c62828}}
@media (prefers-color-scheme:dark){{:root{{--bg:#0f1218;--fg:#e8ebf0;--mut:#98a2b3;--card:#171b23;--bd:#262c37;--ok:#3ecf9a;--replace:#6ea8ff;--attention:#f2b04c;--broken:#ff7b72}}}}
*{{box-sizing:border-box}}body{{margin:0;padding:32px 20px;background:var(--bg);color:var(--fg);font:15px/1.5 system-ui,Segoe UI,sans-serif}}
main{{max-width:900px;margin:auto}}h1{{margin:0 0 4px;font-size:24px}}.sub{{color:var(--mut);margin:0 0 24px;word-break:break-all}}
.stats{{display:grid;grid-template-columns:repeat(4,1fr);gap:10px;margin-bottom:24px}}
.stat{{background:var(--card);border:1px solid var(--bd);border-radius:10px;padding:14px}}.stat b{{display:block;font-size:26px}}.stat span{{color:var(--mut);font-size:13px}}
details{{background:var(--card);border:1px solid var(--bd);border-radius:10px;margin-bottom:8px;padding:10px 14px}}
summary{{cursor:pointer;display:flex;gap:10px;align-items:center;flex-wrap:wrap}}.note{{color:var(--mut);font-size:13px;margin-left:auto}}
.pill{{font-size:11px;text-transform:uppercase;letter-spacing:.04em;padding:2px 8px;border-radius:99px;border:1px solid currentColor}}
.pill.ok{{color:var(--ok)}}.pill.replace{{color:var(--replace)}}.pill.attention{{color:var(--attention)}}.pill.broken{{color:var(--broken)}}
ul{{margin:10px 0 2px;padding-left:18px}}li{{margin:4px 0}}li.error{{color:var(--broken)}}li.warn{{color:var(--attention)}}li code{{color:var(--mut);margin-right:6px}}.none{{color:var(--mut);margin:8px 0 2px}}
@media (max-width:600px){{.stats{{grid-template-columns:repeat(2,1fr)}}}}
</style></head><body><main><h1>UniqCore migration report</h1><p class="sub">{e(root)}</p>
<div class="stats"><div class="stat"><b style="color:var(--ok)">{counts['ok']}</b><span>run as-is</span></div>
<div class="stat"><b style="color:var(--replace)">{counts['replace']}</b><span>replace with uq-*</span></div>
<div class="stat"><b style="color:var(--attention)">{counts['attention']}</b><span>need attention</span></div>
<div class="stat"><b style="color:var(--broken)">{counts['broken']}</b><span>broken</span></div></div>
{''.join(rows)}</main></body></html>"""
    open(path, "w", encoding="utf-8").write(doc)


# ----------------------------------------------------------------------------- cfg
def cmd_cfg(a):
    if not os.path.isfile(a.path):
        sys.exit(f"Not a file: {a.path}")
    known = uq_resources()
    src = open(a.path, encoding="utf-8").read().splitlines()
    out, notes, kept = [], [], []
    has_core = has_qbx = False
    for line in src:
        m = re.match(r"^(\s*)(ensure|start|restart|stop)\s+(\S+)(.*)$", line)
        if m:
            ind, verb, res, rest = m.groups()
            if res == "[qb]":
                line = f"{ind}{verb} [uq]{rest}"
                notes.append("[qb] -> [uq]")
            else:
                new = qb_to_uq(res, known)
                if new:
                    line = f"{ind}{verb} {new}{rest}"
                    notes.append(f"{res} -> {new}")
                elif res.startswith("qb-"):
                    kept.append(res)
            if re.match(r"^\s*(ensure|start)\s+uq-core\b", line):
                has_core = True
            if re.match(r"^\s*(ensure|start)\s+qbx_core\b", line):
                has_qbx = True
        out.append(line)

    if a.add_qbx and not has_qbx:
        idx = next((i for i, l in enumerate(out) if re.match(r"^\s*(ensure|start)\s+uq-core\b", l)), None)
        if idx is None:
            notes.append("uq-core line not found - add 'ensure qbx_core' after it yourself")
        else:
            out.insert(idx + 1, "ensure qbx_core")
            notes.append("added: ensure qbx_core (after uq-core)")
        if not any(re.match(r"^\s*(ensure|start)\s+ox_lib\b", l) for l in out):
            notes.append("ox_lib is not started - qbx_core needs it (ensure ox_lib before uq-core)")

    diff = list(difflib.unified_diff(src, out, "server.cfg", "server.cfg (uniqcore)", lineterm=""))
    if not diff:
        print("server.cfg needs no changes.")
    else:
        print("\n".join(diff))
    for n in notes:
        print(f"  * {n}")
    if kept:
        print("  * no uq-* equivalent (left as is, check them): " + ", ".join(sorted(set(kept))))
    if has_core is False and not any("uq-core" in l for l in out):
        print("  * 'ensure uq-core' is missing - start it after oxmysql")
    if a.write and diff:
        b = backup(a.path)
        open(a.path, "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")
        print(f"\nWritten. Backup: {b}")
    elif diff:
        print("\nDry run. Add --write to apply.")
    return 0


# ----------------------------------------------------------------------------- db
TABLE_RX = re.compile(r"CREATE TABLE(?: IF NOT EXISTS)?\s+`([^`]+)`\s*\((.*?)\n\)[^;]*;", re.S | re.I)


def parse_schema(text):
    tables = {}
    for m in TABLE_RX.finditer(text):
        cols = {}
        for line in m.group(2).splitlines():
            line = line.strip().rstrip(",")
            cm = re.match(r"^`([^`]+)`\s+(.*)$", line)
            if cm:
                cols[cm.group(1)] = cm.group(2)
        tables.setdefault(m.group(1), {"cols": cols, "sql": m.group(0)})  # first one wins, like IF NOT EXISTS
    return tables


def cmd_db(a):
    if not os.path.isfile(a.dump):
        sys.exit(f"Not a file: {a.dump}")
    if not os.path.isfile(a.schema):
        sys.exit(f"UniqCore schema not found: {a.schema}")
    target = parse_schema(open(a.schema, encoding="utf-8", errors="ignore").read())

    dump_schema_txt, hits, inserts = [], {}, {}
    known = uq_resources()
    names = sorted({"qb-core"} | {"qb-" + n[3:] for n in known}, key=len, reverse=True)
    name_rx = re.compile(r"(?<![A-Za-z0-9_-])(" + "|".join(re.escape(n) for n in names) + r")(?![A-Za-z0-9_])")
    ins_rx = re.compile(r"^INSERT INTO `([^`]+)`", re.I)

    rewrite_fh = None
    if a.rewrite:
        os.makedirs(os.path.dirname(os.path.abspath(a.rewrite)), exist_ok=True)
        rewrite_fh = open(a.rewrite, "w", encoding="utf-8", newline="")

    in_create = False
    cur = None
    with open(a.dump, encoding="utf-8", errors="replace", newline="") as fh:
        for line in fh:
            if line.lstrip().upper().startswith("CREATE TABLE"):
                in_create = True
            if in_create:
                dump_schema_txt.append(line)
                if line.rstrip().endswith(";"):
                    in_create = False
            out_line = line
            im = ins_rx.match(line)
            if im:
                cur = im.group(1)  # mariadb-dump puts one row per following line until ';'
                inserts[cur] = inserts.get(cur, 0) + 1
            if cur:
                t = cur
                found = list(name_rx.finditer(line))
                if found:
                    h = hits.setdefault(t, {"count": 0, "names": {}, "sample": None,
                                            "scoped": t in target or t in (a.rewrite_tables or [])})
                    for m in found:
                        h["count"] += 1
                        h["names"][m.group(1)] = h["names"].get(m.group(1), 0) + 1
                    if h["sample"] is None:
                        m = found[0]
                        h["sample"] = line[max(0, m.start() - 22):m.end() + 22].replace("\n", " ")
                    if rewrite_fh and h["scoped"]:
                        out_line = name_rx.sub(lambda m: "uq-" + m.group(1)[3:], line)
            if cur and line.rstrip().endswith(";"):
                cur = None
            if rewrite_fh:
                rewrite_fh.write(out_line)
    if rewrite_fh:
        rewrite_fh.close()

    have = parse_schema("".join(dump_schema_txt))
    create, alter, extra = [], [], []
    for t, spec in target.items():
        if t not in have:
            sql = spec["sql"]
            if "IF NOT EXISTS" not in sql.upper():
                sql = re.sub(r"CREATE TABLE", "CREATE TABLE IF NOT EXISTS", sql, count=1, flags=re.I)
            create.append((t, sql))
            continue
        for c, d in spec["cols"].items():
            if c not in have[t]["cols"]:
                stmt = f"ALTER TABLE `{t}` ADD COLUMN `{c}` {d}".replace("\\", "\\\\").replace("'", "''")
                alter.append((t, c,
                    f"SET @s = (SELECT IF(COUNT(*) = 0, '{stmt}', 'SELECT 1') FROM information_schema.COLUMNS "
                    f"WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = '{t}' AND COLUMN_NAME = '{c}');\n"
                    f"PREPARE st FROM @s; EXECUTE st; DEALLOCATE PREPARE st;"))
    extra = sorted(t for t in have if t not in target)

    print(f"\nDatabase check: {a.dump}")
    print(f"  dump tables {len(have)} | UniqCore tables {len(target)}")
    print(f"  missing tables {len(create)} | missing columns {len(alter)} | custom tables (untouched) {len(extra)}")
    for t, _ in create:
        print(f"    + CREATE TABLE {t}")
    for t, c, _ in alter:
        print(f"    + {t}.{c}")
    if extra and a.verbose:
        print("  custom tables: " + ", ".join(extra))

    if hits:
        print("\n  Old resource names found inside your data (review before rewriting):")
        for t, h in sorted(hits.items(), key=lambda kv: -kv[1]["count"]):
            top = ", ".join(f"{n} x{c}" for n, c in sorted(h["names"].items(), key=lambda kv: -kv[1])[:4])
            tag = "UniqCore table" if t in target else "custom table"
            print(f"    {t:26} {h['count']:>4} hits  [{tag}]  {top}")
            print(f"        e.g. ...{h['sample']}...")
        skipped = [t for t, h in hits.items() if not h["scoped"]]
        if a.rewrite:
            print(f"  Rewritten copy of the dump: {a.rewrite}  (exact resource names, INSERT lines of UniqCore tables only)")
            if skipped:
                print("  Skipped custom tables (free text could be damaged): " + ", ".join(skipped))
                print("  Include one on purpose with --rewrite-tables TABLE")
        else:
            print("  Add --rewrite NEW.sql to write a copy of the dump with these renamed to uq-*.")
            print("  Only UniqCore tables are rewritten; custom tables need --rewrite-tables TABLE.")
    else:
        print("\n  No old qb-* resource names in your data - nothing to rewrite.")

    legacy = {"gloveboxitems", "stashitems", "trunkitems"} & set(have)
    if legacy and "inventories" not in have:
        print("\n  Old qb-inventory tables detected (" + ", ".join(sorted(legacy)) + ").")
        print("  Run sql/resources/uq-inventory__migrate.sql after the schema migration to move them to 'inventories'.")

    os.makedirs(a.out, exist_ok=True)
    mig = os.path.join(a.out, "uq-schema-migration.sql")
    with open(mig, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("-- UniqCore schema migration\n-- Generated " + datetime.datetime.now().isoformat(timespec="seconds") + "\n")
        fh.write("-- BACK UP FIRST: mysqldump -u USER -p --routines DATABASE > before-uniqcore.sql\n")
        fh.write("-- Only adds missing tables / columns. Nothing is dropped or modified.\n")
        fh.write("-- Safe to run more than once. Indexes and foreign keys are NOT generated.\n\n")
        for t, sql in create:
            fh.write(f"-- table {t}\n{sql}\n\n")
        for t, c, sql in alter:
            fh.write(f"-- {t}.{c}\n{sql}\n\n")
    print(f"\n  Migration script: {mig}")
    print("  Backup first:  mysqldump -u USER -p --routines DATABASE > before-uniqcore.sql")
    return 0


# ----------------------------------------------------------------------------- convert
def cmd_convert(a):
    spec = importlib.util.spec_from_file_location("uq_convert", os.path.join(HERE, "uq-convert.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    if not os.path.isdir(a.path):
        sys.exit(f"Not a directory: {a.path}")
    targets = [a.path]
    if a.only:
        targets = []
        for name in a.only:
            hit = [p for p in find_resources(a.path) if os.path.basename(p) == name]
            if not hit:
                print(f"  not found: {name}")
            targets += hit
    if not targets:
        sys.exit("Nothing to convert.")
    for t in targets:
        argv = ["uq-convert.py", t] + (["--dry-run"] if a.dry_run else []) + (["--backup"] if a.backup else [])
        print(f"\n== {t}")
        old = sys.argv
        sys.argv = argv
        try:
            mod.main()
        finally:
            sys.argv = old
    return 0


# ----------------------------------------------------------------------------- main
def main():
    ap = argparse.ArgumentParser(description="Move a QBCore server to UniqCore",
                                 formatter_class=argparse.RawDescriptionHelpFormatter, epilog=__doc__)
    sp = ap.add_subparsers(dest="cmd", required=True)

    s = sp.add_parser("scan", help="scan resources for compatibility")
    s.add_argument("path", help="server folder or resources folder")
    s.add_argument("--html", metavar="FILE")
    s.add_argument("--json", metavar="FILE")
    s.add_argument("--all", action="store_true", help="also list resources that are fine")
    s.add_argument("--max-issues", type=int, default=6)
    s.set_defaults(fn=cmd_scan)

    s = sp.add_parser("cfg", help="rewrite server.cfg")
    s.add_argument("path")
    s.add_argument("--add-qbx", action="store_true", help="add 'ensure qbx_core' after uq-core")
    s.add_argument("--write", action="store_true")
    s.set_defaults(fn=cmd_cfg)

    s = sp.add_parser("db", help="check a mysqldump against the UniqCore schema")
    s.add_argument("dump", help="mysqldump .sql file")
    s.add_argument("--schema", default=INSTALL_SQL)
    s.add_argument("--out", default="uq-migration")
    s.add_argument("--rewrite", metavar="NEW.sql")
    s.add_argument("--rewrite-tables", nargs="+", metavar="TABLE",
                   help="also rewrite these custom tables (default: UniqCore tables only)")
    s.add_argument("-v", "--verbose", action="store_true")
    s.set_defaults(fn=cmd_db)

    s = sp.add_parser("convert", help="convert resources to native UniqCore naming")
    s.add_argument("path")
    s.add_argument("--only", nargs="+", metavar="RESOURCE")
    s.add_argument("--dry-run", action="store_true")
    s.add_argument("--backup", action="store_true")
    s.set_defaults(fn=cmd_convert)

    a = ap.parse_args()
    sys.exit(a.fn(a) or 0)


if __name__ == "__main__":
    main()
