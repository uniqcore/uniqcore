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

ESX servers (es_extended bridge, see docs/ESX.md)
  esx-scan   Scan a server folder: which ESX resources run through the bridge, which need attention.
  esx-cfg    Rewrite server.cfg (esx_* -> uq-*, [esx] -> [uq], adds es_extended after uq-core).
  esx-jobs   Turn the ESX `jobs` / `job_grades` tables of a dump into a UniqCore jobs file.
  esx-items  Turn the ESX `items` table of a dump into a UniqCore items file.
  esx-db     Turn `users` / `owned_vehicles` of a dump into players / player_vehicles (SQL script).

Nothing is changed unless you pass --write / --rewrite / --apply. Every write keeps a backup.
No third-party Python packages are needed.

Examples
  python tools/uq-migrate.py scan   /srv/fxserver --html report.html
  python tools/uq-migrate.py cfg    /srv/fxserver/server.cfg --add-qbx
  python tools/uq-migrate.py cfg    /srv/fxserver/server.cfg --add-qbx --write
  python tools/uq-migrate.py db     backup.sql --out migration/
  python tools/uq-migrate.py convert /srv/fxserver/resources --only cool-script --dry-run
  python tools/uq-migrate.py esx-scan /srv/fxserver --html report.html
  python tools/uq-migrate.py esx-cfg  /srv/fxserver/server.cfg --write
  python tools/uq-migrate.py esx-jobs backup.sql --install resources/[uq]/uq-core
  python tools/uq-migrate.py esx-items backup.sql --install resources/[uq]/uq-core
  python tools/uq-migrate.py esx-db   backup.sql --out migration/ --rewrite migration/dump-uq.sql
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


# ============================================================================= ESX
# ESX -> UniqCore: esx-scan, esx-cfg, esx-jobs, esx-items, esx-db
# The es_extended bridge (resources/[uq]/es_extended) runs ESX scripts on uq-core. These commands
# move the server around it: resources, server.cfg, jobs, items and the database.
import hashlib

ESX_EQUIV = {
    "esx_policejob": "uq-policejob", "esx_ambulancejob": "uq-ambulancejob",
    "esx_vehicleshop": "uq-vehicleshop", "esx_mechanicjob": "uq-mechanicjob",
    "esx_lscustom": "uq-mechanicjob", "esx_taxijob": "uq-taxijob", "esx_shops": "uq-shops",
    "esx_weashop": "uq-shops", "esx_garage": "uq-garages", "esx_advancedgarage": "uq-garages",
    "esx_banking": "uq-banking", "esx_atm": "uq-banking", "esx_property": "uq-houses",
    "esx_realestateagentjob": "uq-houses", "esx_jail": "uq-prison", "esx_basicneeds": "uq-hud",
    "esx_status": "uq-hud", "esx_hud": "uq-hud", "esx_multicharacter": "uq-multicharacter",
    "esx_identity": "uq-multicharacter", "esx_skin": "uq-clothing", "skinchanger": "uq-clothing",
    "esx_barbershop": "uq-clothing", "esx_clotheshop": "uq-clothing", "esx_society": "uq-management",
    "esx_vehiclelock": "uq-vehiclekeys", "esx_drugs": "uq-drugs", "esx_garbagejob": "uq-garbagejob",
    "esx_busjob": "uq-busjob", "esx_radio": "uq-radio", "esx_scoreboard": "uq-scoreboard",
    "esx_cityhall": "uq-cityhall", "esx_carwash": "uq-smallresources",
}
# these only need the ESX API of the bridge (menus are drawn by esx_menu_*, which call ESX.UI.Menu)
ESX_LIBS = {"es_extended", "esx_menu_default", "esx_menu_dialog", "esx_menu_list", "esx_addonaccount",
            "esx_addoninventory", "esx_datastore", "esx_notify", "esx_textui", "oxmysql", "mysql-async", "ox_lib"}
ESX_TWO_LEVEL = {"Game", "UI", "Streaming", "OneSync", "Math", "Table", "Scoreboard"}
ESX_LUA = os.path.join(UQ_DIR, "es_extended")


def esx_bridge_api():
    """Names the es_extended bridge provides: ESX.* functions and xPlayer methods."""
    esx, xplayer = set(), set()
    for rel in ("server/main.lua", "client/main.lua", "shared/main.lua"):
        txt = read_text(os.path.join(ESX_LUA, rel)) or ""
        esx |= set(re.findall(r"function ESX\.([\w.]+)\s*\(", txt))
        esx |= set(re.findall(r"^ESX\.(\w+)\s*=\s*ESX\.", txt, re.M))
        xplayer |= set(re.findall(r"\bself\.(\w+)\s*=\s*function", txt))
    return esx, xplayer


ESX_CALL = re.compile(r"\bESX\.([A-Za-z_]\w*(?:\.[A-Za-z_]\w*){0,2})\s*\(")
XPLAYER_CALL = re.compile(r"\b(x[A-Z]\w*)\.([A-Za-z_]\w*)\s*\(")
SQL_WRITE = re.compile(r"\b(UPDATE\s+`?(users|owned_vehicles)`?\s+SET|INSERT\s+INTO\s+`?(users|owned_vehicles)`?\b"
                       r"|DELETE\s+FROM\s+`?(users|owned_vehicles)`?\b)", re.I)


def scan_esx_resource(path, known, api):
    name = os.path.basename(path)
    esx_api, xp_api = api
    issues = []

    def add(sev, code, msg, file, line):
        issues.append({"sev": sev, "code": code, "msg": msg,
                       "file": os.path.relpath(file, path).replace("\\", "/"), "line": line})

    equivalent = ESX_EQUIV.get(name)
    if equivalent and equivalent not in known:
        equivalent = None
    kind = "third-party"
    if name in ESX_EQUIV:
        kind = "official-esx" if equivalent else "esx-named"
    elif name in ESX_LIBS:
        kind = "library"
    elif name in known:
        kind = "uniqcore"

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

                for m in re.finditer(r"exports(?:\[\s*['\"]([\w-]+)['\"]\s*\]|\.([\w]+))\s*:", line):
                    dep = m.group(1) or m.group(2)
                    if dep.startswith("esx_") or dep == "skinchanger":
                        if dep in ESX_LIBS or ESX_EQUIV.get(dep) in known:
                            if dep in ESX_EQUIV:
                                add("warn", "ESX_DEP_REPLACED",
                                    f"uses exports['{dep}'] - UniqCore has {ESX_EQUIV[dep]}, but the exports differ", fp, i)
                            continue
                        add("error", "MISSING_ESX_DEP", f"uses exports['{dep}'] - UniqCore has no equivalent", fp, i)

                if re.search(r"exports(\.ox_inventory|\[\s*['\"]ox_inventory['\"]\s*\])", line) or (
                        f == "fxmanifest.lua" and "ox_inventory" in line):
                    add("warn", "OX_INVENTORY",
                        "needs ox_inventory - UniqCore ships uq-inventory, ox_inventory is not bridged", fp, i)

                for m in ESX_CALL.finditer(line):
                    parts = m.group(1).split(".")
                    cand = ".".join(parts[:3] if parts[0] == "UI" else parts[:2] if parts[0] in ESX_TWO_LEVEL else parts[:1])
                    if cand not in esx_api:
                        add("warn", "ESX_API_MISSING", f"ESX.{cand}() is not provided by the es_extended bridge", fp, i)

                for m in XPLAYER_CALL.finditer(line):
                    if m.group(2) not in xp_api and m.group(2) not in {"source", "identifier", "job", "name"}:
                        add("warn", "XPLAYER_METHOD_MISSING",
                            f"{m.group(1)}.{m.group(2)}() is not provided by the es_extended bridge", fp, i)

                if SQL_WRITE.search(line):
                    add("warn", "SQL_USERS_WRITE",
                        "writes to users / owned_vehicles - UniqCore uses players / player_vehicles "
                        "(esx_compat_views.sql is read-only); change the query or the script", fp, i)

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
    if kind == "official-esx":
        status, note = "replace", f"use {equivalent} (already in UniqCore)"
    elif kind == "uniqcore":
        status, note = "ok", "native UniqCore resource"
    elif kind == "library":
        status, note = "ok", "library / provided by the ESX bridge"
    elif worst >= 2:
        status, note = "broken", "uses something UniqCore does not provide"
    elif worst == 1:
        status, note = "attention", "works with the bridge, but check the warnings"
    else:
        status, note = "ok", "runs through the es_extended bridge"
    return {"name": name, "path": path, "kind": kind, "status": status, "note": note,
            "equivalent": equivalent, "issues": merged}


def cmd_esx_scan(a):
    if not os.path.isdir(a.path):
        sys.exit(f"Not a directory: {a.path}")
    known, api = uq_resources(), esx_bridge_api()
    results = [scan_esx_resource(p, known, api) for p in find_resources(a.path)]
    if not results:
        sys.exit("No resources found (looked for fxmanifest.lua / __resource.lua).")
    order = {"broken": 0, "attention": 1, "replace": 2, "ok": 3}
    results.sort(key=lambda r: (order[r["status"]], r["name"]))
    counts = {k: sum(1 for r in results if r["status"] == k) for k in order}
    icon = {"broken": "[X]", "attention": "[!]", "replace": "[>]", "ok": "[ok]"}
    print(f"\nUniqCore ESX migration scan: {a.path}")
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
        json.dump({"root": a.path, "counts": counts, "resources": results},
                  open(a.json, "w", encoding="utf-8"), indent=2)
        print(f"\nJSON report: {a.json}")
    if a.html:
        write_html(a.html, a.path, counts, results)
        print(f"HTML report: {a.html}")
    return 1 if counts["broken"] else 0


# ----------------------------------------------------------------------------- esx-cfg
def cmd_esx_cfg(a):
    if not os.path.isfile(a.path):
        sys.exit(f"Not a file: {a.path}")
    known = uq_resources()
    src = open(a.path, encoding="utf-8").read().splitlines()
    out, notes, kept, seen = [], [], [], set()
    has_core = has_bridge = False
    for line in src:
        m = re.match(r"^(\s*)(ensure|start|restart|stop)\s+(\S+)(.*)$", line)
        if m:
            ind, verb, res, rest = m.groups()
            if res == "[esx]":
                line = f"{ind}{verb} [uq]{rest}"
                notes.append("[esx] -> [uq]")
            elif res in ESX_EQUIV and ESX_EQUIV[res] in known:
                new = ESX_EQUIV[res]
                if (verb, new) in seen:
                    notes.append(f"{res} removed ({new} is already started)")
                    continue
                seen.add((verb, new))
                line = f"{ind}{verb} {new}{rest}"
                notes.append(f"{res} -> {new}")
            elif res.startswith("esx_") and res not in ESX_LIBS:
                kept.append(res)
            if re.match(r"^\s*(ensure|start)\s+uq-core\b", line):
                has_core = True
            if re.match(r"^\s*(ensure|start)\s+es_extended\b", line):
                has_bridge = True
        out.append(line)

    core_idx = next((i for i, l in enumerate(out) if re.match(r"^\s*(ensure|start)\s+uq-core\b", l)), None)
    bridge_idx = next((i for i, l in enumerate(out) if re.match(r"^\s*(ensure|start)\s+es_extended\b", l)), None)
    if core_idx is None:
        notes.append("'ensure uq-core' is missing - start it after oxmysql, then es_extended")
    elif bridge_idx is None:
        out.insert(core_idx + 1, "ensure es_extended")
        notes.append("added: ensure es_extended (after uq-core)")
    elif bridge_idx < core_idx:
        line = out.pop(bridge_idx)
        out.insert(core_idx, line)  # core index shifted by the pop
        notes.append("moved: ensure es_extended after uq-core")

    diff = list(difflib.unified_diff(src, out, "server.cfg", "server.cfg (uniqcore)", lineterm=""))
    print("\n".join(diff) if diff else "server.cfg needs no changes.")
    for n in notes:
        print(f"  * {n}")
    if kept:
        print("  * no uq-* equivalent (left as is, check them with esx-scan): " + ", ".join(sorted(set(kept))))
    if a.write and diff:
        b = backup(a.path)
        open(a.path, "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")
        print(f"\nWritten. Backup: {b}")
    elif diff:
        print("\nDry run. Add --write to apply.")
    return 0


# ----------------------------------------------------------------------------- SQL dump reading
_UNESC = {"0": "\0", "'": "'", '"': '"', "b": "\b", "n": "\n", "r": "\r", "t": "\t", "Z": "\x1a", "\\": "\\"}
_TOKEN = re.compile(r"\s*(?:'((?:[^'\\]|\\.|'')*)'|(NULL)|([-+]?\d[\d.eE+-]*)|(0x[0-9A-Fa-f]+)|(_\w+\s+'(?:[^'\\]|\\.|'')*'))",
                    re.S | re.I)
_ESC = re.compile(r"\\(.)|''", re.S)


def _unescape(s):
    return _ESC.sub(lambda m: "'" if m.group(0) == "''" else _UNESC.get(m.group(1), m.group(1)), s)


def _num(tok):
    try:
        return int(tok)
    except ValueError:
        try:
            return float(tok)
        except ValueError:
            return tok


def parse_value_rows(text):
    """Rows of an INSERT ... VALUES (...),(...); statement body."""
    rows, i, n = [], 0, len(text)
    while i < n:
        if text[i] != "(":
            i += 1
            continue
        i += 1
        row = []
        while i < n:
            m = _TOKEN.match(text, i)
            if not m:
                break
            if m.group(1) is not None:
                row.append(_unescape(m.group(1)))
            elif m.group(2):
                row.append(None)
            elif m.group(3) is not None:
                row.append(_num(m.group(3)))
            else:
                row.append(m.group(0).strip())
            i = m.end()
            while i < n and text[i] in " \t\r\n":
                i += 1
            if i < n and text[i] == ",":
                i += 1
                continue
            if i < n and text[i] == ")":
                i += 1
            break
        rows.append(row)
    return rows


_INS = re.compile(r"^INSERT\s+(?:IGNORE\s+)?INTO\s+`?([^`\s(]+)`?\s*(?:\(([^)]*)\))?\s*VALUES\s*", re.I)


def dump_tables(path, wanted, schema_cols):
    """{table: [ {column: value} ]} for the wanted tables of a mysqldump file."""
    out = {t: [] for t in wanted}
    cur = None
    buf = []

    def flush():
        nonlocal cur, buf
        if cur is None:
            return
        table, cols = cur
        for row in parse_value_rows("".join(buf)):
            c = cols or schema_cols.get(table, [])
            out[table].append({c[k]: row[k] for k in range(min(len(c), len(row)))})
        cur, buf = None, []

    with open(path, encoding="utf-8", errors="replace", newline="") as fh:
        for line in fh:
            if cur is None:
                m = _INS.match(line)
                if not m or m.group(1) not in wanted:
                    continue
                cols = [c.strip().strip("`") for c in m.group(2).split(",")] if m.group(2) else None
                cur = (m.group(1), cols)
                buf = [line[m.end():]]
            else:
                buf.append(line)
            if "".join(buf[-1:]).rstrip().endswith(";"):
                flush()
    flush()
    return out


def sql_str(v):
    if v is None:
        return "NULL"
    if isinstance(v, bool):
        return "1" if v else "0"
    if isinstance(v, (int, float)):
        return str(v)
    return "'" + str(v).replace("\\", "\\\\").replace("'", "''") + "'"


def lua_str(v):
    return "'" + str(v).replace("\\", "\\\\").replace("'", "\\'").replace("\n", " ").replace("\r", "") + "'"


def esx_read(dump, tables):
    if not os.path.isfile(dump):
        sys.exit(f"Not a file: {dump}")
    schema = parse_schema(open(dump, encoding="utf-8", errors="ignore").read())
    cols = {t: list(spec["cols"]) for t, spec in schema.items()}
    return schema, dump_tables(dump, set(tables), cols)


def uq_names(pattern, regexes):
    """Names defined in uq-core/shared/<pattern>*.lua (items / jobs / vehicles)."""
    found = set()
    core = os.path.join(UQ_DIR, "uq-core", "shared")
    if not os.path.isdir(core):
        return found
    for f in os.listdir(core):
        if pattern in f and f.endswith(".lua"):
            txt = read_text(os.path.join(core, f)) or ""
            for rx in regexes:
                found |= set(re.findall(rx, txt, re.M))
    return found


def uq_item_names():
    return {n.lower() for n in uq_names("items", [r"name\s*=\s*'([^']+)'", r"Items\['([^']+)'\]"])}


def uq_job_names():
    return uq_names("jobs", [r"^\s*(\w+)\s*=\s*\{\s*\n?\s*label\s*=", r"Jobs\['([^']+)'\]"])


def joaat(s):
    h = 0
    for ch in s.lower().encode():
        h = (h + ch) & 0xFFFFFFFF
        h = (h + (h << 10)) & 0xFFFFFFFF
        h ^= h >> 6
    h = (h + (h << 3)) & 0xFFFFFFFF
    h ^= h >> 11
    h = (h + (h << 15)) & 0xFFFFFFFF
    return h


def signed32(h):
    h &= 0xFFFFFFFF
    return h - 0x100000000 if h >= 0x80000000 else h


def uq_vehicle_hashes():
    names = uq_names("vehicles", [r"model\s*=\s*'([^']+)'"])
    return {joaat(n): n for n in names}


def read_json(v, default):
    if v is None or v == "":
        return default
    if isinstance(v, (dict, list)):
        return v
    try:
        return json.loads(v)
    except (TypeError, ValueError):
        return default


def install_shared(core_dir, filename, content_path, after):
    """Copies a generated Lua file into uq-core/shared and adds it to fxmanifest.lua after `after`."""
    shared = os.path.join(core_dir, "shared")
    manifest = os.path.join(core_dir, "fxmanifest.lua")
    if not os.path.isdir(shared) or not os.path.isfile(manifest):
        sys.exit(f"Not a uq-core folder: {core_dir}")
    shutil.copy2(content_path, os.path.join(shared, filename))
    txt = open(manifest, encoding="utf-8").read()
    entry = f"'shared/{filename}'"
    if entry in txt:
        print(f"  {filename} is already in fxmanifest.lua")
        return
    marker = f"'{after}',"
    if marker not in txt:
        print(f"  could not find {after} in fxmanifest.lua - add  {entry}  after it yourself")
        return
    b = backup(manifest)
    open(manifest, "w", encoding="utf-8", newline="\n").write(txt.replace(marker, f"{marker}\n    {entry},", 1))
    print(f"  fxmanifest.lua updated (backup: {b})")


# ----------------------------------------------------------------------------- esx-jobs
def cmd_esx_jobs(a):
    schema, data = esx_read(a.dump, ["jobs", "job_grades"])
    if "jobs" not in schema:
        sys.exit("No `jobs` table in the dump (is this an ESX database?).")
    known = uq_job_names() if a.skip_existing else set()
    bosses = {b.lower() for b in a.boss_grade}
    leo, ems = {x.lower() for x in a.leo}, {x.lower() for x in a.ems}
    grades = {}
    for g in data["job_grades"]:
        grades.setdefault(g.get("job_name"), []).append(g)
    lines = ["-- Generated by uq-migrate esx-jobs from your ESX `jobs` / `job_grades` tables.",
             f"-- {datetime.datetime.now().isoformat(timespec='seconds')}", ""]
    written = skipped = 0
    for job in data["jobs"]:
        name = str(job.get("name"))
        if name in known:
            skipped += 1
            continue
        gl = sorted(grades.get(name, []), key=lambda g: int(g.get("grade") or 0))
        if not gl:
            gl = [{"grade": 0, "name": "employee", "label": "Employee", "salary": 0}]
        jtype = "leo" if name.lower() in leo else "ems" if name.lower() in ems else None
        lines.append(f"UQCore.Shared.Jobs[{lua_str(name)}] = {{")
        lines.append(f"    label = {lua_str(job.get('label') or name)},")
        if jtype:
            lines.append(f"    type = {lua_str(jtype)},")
        lines.append("    defaultDuty = true,")
        lines.append("    offDutyPay = false,")
        lines.append("    grades = {")
        for g in gl:
            boss = str(g.get("name", "")).lower() in bosses
            label = g.get("label") or g.get("name") or "Grade"
            lines.append(f"        [{lua_str(int(g.get('grade') or 0))}] = {{ name = {lua_str(label)}, "
                         f"payment = {int(g.get('salary') or 0)}{', isboss = true' if boss else ''} }},")
        lines.append("    },")
        lines.append("}")
        lines.append("")
        written += 1
    os.makedirs(a.out, exist_ok=True)
    path = os.path.join(a.out, "esx_jobs.lua")
    open(path, "w", encoding="utf-8", newline="\n").write("\n".join(lines))
    print(f"\nESX jobs: {written} written, {skipped} skipped (already in UniqCore)")
    print(f"  {path}")
    if a.install:
        install_shared(a.install, "esx_jobs.lua", path, "shared/jobs.lua")
    else:
        print("  Install: copy it to uq-core/shared/ and add 'shared/esx_jobs.lua' to the shared_scripts of "
              "uq-core/fxmanifest.lua after 'shared/jobs.lua'  (or run again with --install PATH/TO/uq-core)")
    return 0


# ----------------------------------------------------------------------------- esx-items
def cmd_esx_items(a):
    schema, data = esx_read(a.dump, ["items"])
    if "items" not in schema:
        sys.exit("No `items` table in the dump (is this an ESX database?).")
    known = uq_item_names()
    lines = ["-- Generated by uq-migrate esx-items from your ESX `items` table.",
             f"-- {datetime.datetime.now().isoformat(timespec='seconds')}",
             "-- ESX weights (kg) are converted to grams for uq-inventory. Add the item images to uq-inventory/html/images.", ""]
    written = skipped = 0
    for it in data["items"]:
        name = str(it.get("name", "")).lower()
        if not name or name in known:
            skipped += 1
            continue
        weight = it.get("weight")
        grams = int(float(weight) * a.weight_scale) if isinstance(weight, (int, float)) else 1000
        lines.append(f"UQCore.Shared.Items[{lua_str(name)}] = {{ name = {lua_str(name)}, label = {lua_str(it.get('label') or name)}, "
                     f"weight = {grams}, type = 'item', image = {lua_str(name + '.png')}, unique = false, useable = false, "
                     f"shouldClose = true, combinable = nil, description = '' }}")
        written += 1
    os.makedirs(a.out, exist_ok=True)
    path = os.path.join(a.out, "esx_items.lua")
    open(path, "w", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
    print(f"\nESX items: {written} written, {skipped} skipped (already in UniqCore)")
    print(f"  {path}")
    if a.install:
        install_shared(a.install, "esx_items.lua", path, "shared/items.lua")
    else:
        print("  Install: copy it to uq-core/shared/ and add 'shared/esx_items.lua' to the shared_scripts of "
              "uq-core/fxmanifest.lua after 'shared/items.lua'  (or run again with --install PATH/TO/uq-core)")
    return 0


# ----------------------------------------------------------------------------- esx-db
IDENT_RX = re.compile(r"^(?:char(\d+):)?(.*)$")
DEFAULT_POS = {"x": -1035.71, "y": -2731.87, "z": 12.86, "w": 0.0}


def esx_split_identifier(raw):
    m = IDENT_RX.match(raw)
    char = int(m.group(1)) if m.group(1) else None
    rest = m.group(2)
    if rest.startswith(("license:", "license2:")):
        lic = "license:" + rest.split(":", 1)[1]
    elif re.fullmatch(r"[0-9a-f]{40}", rest):
        lic = "license:" + rest
    else:
        lic = rest  # steam: / other identifier type - kept as it is
    return char, lic


def make_citizenid(raw, used):
    n = 0
    while True:
        h = hashlib.sha1((raw if n == 0 else f"{raw}#{n}").encode()).hexdigest()
        cid = "".join(chr(65 + int(h[i * 2:i * 2 + 2], 16) % 26) for i in range(3)) + f"{int(h[6:14], 16) % 100000:05d}"
        if cid not in used:
            used.add(cid)
            return cid
        n += 1


def esx_money(row):
    acc = read_json(row.get("accounts"), None)
    out = {"money": 0, "bank": 0, "black_money": 0}
    if isinstance(acc, dict):
        for k in out:
            out[k] = int(float(acc.get(k) or 0))
    elif isinstance(acc, list):
        for e in acc:
            if isinstance(e, dict) and e.get("name") in out:
                out[e["name"]] = int(float(e.get("money") or 0))
    else:
        for k in out:
            out[k] = int(float(row.get(k) or 0))
    return out


def esx_inventory(row, known, item_map, weapons_ok=True):
    """ESX inventory + loadout -> uq-inventory JSON. Returns (json_text, dropped_item_names)."""
    inv = read_json(row.get("inventory"), {})
    pairs = []
    if isinstance(inv, dict):
        pairs = list(inv.items())
    elif isinstance(inv, list):
        pairs = [(e.get("name"), e.get("count")) for e in inv if isinstance(e, dict)]
    items, dropped, slot = [], [], 1
    for name, count in pairs:
        count = int(float(count or 0))
        if not name or count <= 0:
            continue
        uq = item_map.get(name, name).lower()
        if uq not in known:
            dropped.append(name)
            continue
        items.append({"name": uq, "amount": count, "info": "", "type": "item", "slot": slot})
        slot += 1
    if weapons_ok:
        for w in read_json(row.get("loadout"), []) if isinstance(read_json(row.get("loadout"), []), list) else []:
            if not isinstance(w, dict) or not w.get("name"):
                continue
            uq = item_map.get(w["name"], w["name"]).lower()
            if uq not in known:
                dropped.append(w["name"])
                continue
            serie = hashlib.sha1(f"{row.get('identifier')}{uq}{slot}".encode()).hexdigest()[:8].upper()
            items.append({"name": uq, "amount": 1, "type": "weapon", "slot": slot,
                          "info": {"serie": serie, "quality": 100, "ammo": int(float(w.get("ammo") or 0))}})
            slot += 1
    return json.dumps(items, separators=(",", ":")), dropped


def esx_status(row):
    out = {}
    for e in read_json(row.get("status"), []) if isinstance(read_json(row.get("status"), []), list) else []:
        if isinstance(e, dict) and e.get("name") in ("hunger", "thirst") and isinstance(e.get("val"), (int, float)):
            out[e["name"]] = max(0, min(100, round(e["val"] / 10000)))
    return out


def cmd_esx_db(a):
    schema, data = esx_read(a.dump, ["users", "owned_vehicles"])
    if "users" not in schema:
        sys.exit("No `users` table in the dump (is this an ESX database?).")
    users, vehicles = data["users"], data["owned_vehicles"]
    known_items = uq_item_names()
    known_jobs = uq_job_names()
    hashes = uq_vehicle_hashes()
    item_map = json.load(open(a.item_map, encoding="utf-8")) if a.item_map else {}
    veh_map = {int(k) & 0xFFFFFFFF: v for k, v in json.load(open(a.vehicle_map, encoding="utf-8")).items()} if a.vehicle_map else {}
    if not known_items:
        print("  warning: no UniqCore items found (uq-core/shared/items.lua) - inventories will be empty.\n"
              "           Run the tool from the repository or copy it next to resources/[uq].")

    used, ident_map, per_license = set(), {}, {}
    p_rows, m_rows = [], []
    stats = {"users": 0, "dropped_items": {}, "jobs_unknown": {}, "non_license": 0}
    for row in users:
        raw = str(row.get("identifier") or "")
        if not raw:
            continue
        char, lic = esx_split_identifier(raw)
        if not lic.startswith("license:"):
            stats["non_license"] += 1
        cid = char or (per_license.get(lic, 0) + 1)
        per_license[lic] = max(per_license.get(lic, 0), cid)
        citizenid = make_citizenid(raw, used)
        ident_map[raw] = citizenid

        money = esx_money(row)
        job = str(row.get("job") or "unemployed")
        if job not in known_jobs and known_jobs:
            stats["jobs_unknown"][job] = stats["jobs_unknown"].get(job, 0) + 1
        grade = int(float(row.get("job_grade") or 0))
        first, last = row.get("firstname") or "Unknown", row.get("lastname") or "Unknown"
        sex = str(row.get("sex") or "m").lower()
        pos = read_json(row.get("position"), None)
        if isinstance(pos, dict) and "x" in pos and "y" in pos:
            pos = {"x": pos["x"], "y": pos["y"], "z": pos.get("z", 0.0), "w": pos.get("heading", pos.get("w", 0.0))}
        else:
            pos = DEFAULT_POS
        h = hashlib.sha1(raw.encode()).hexdigest()
        phone = str(row.get("phone_number") or f"{100 + int(h[:4], 16) % 900}{1000000 + int(h[4:12], 16) % 9000000}")
        charinfo = {"firstname": first, "lastname": last, "birthdate": str(row.get("dateofbirth") or "2000-01-01"),
                    "gender": 1 if sex in ("f", "1", "female") else 0, "backstory": "placeholder backstory",
                    "nationality": a.nationality, "phone": phone,
                    "account": f"US0{1 + int(h[12:14], 16) % 9}UQCore{1111 + int(h[14:22], 16) % 8889}"
                               f"{1111 + int(h[22:30], 16) % 8889}{11 + int(h[30:32], 16) % 89}"}
        meta = {"esx_identifier": raw, "esx_loaded": True, "isdead": bool(row.get("is_dead"))}
        meta.update(esx_status(row))
        esx_meta = read_json(row.get("metadata"), None)
        if isinstance(esx_meta, dict) and esx_meta:
            meta["esx_meta"] = esx_meta
        inv_json, dropped = esx_inventory(row, known_items, item_map)
        for d in dropped:
            stats["dropped_items"][d] = stats["dropped_items"].get(d, 0) + 1
        job_json = {"name": job, "label": job, "onduty": True, "type": "none", "isboss": False,
                    "grade": {"name": "", "level": grade, "payment": 0, "isboss": False}}
        gang_json = {"name": "none", "label": "No Gang", "isboss": False,
                     "grade": {"name": "Unaffiliated", "level": 0, "isboss": False}}
        j = lambda v: json.dumps(v, separators=(",", ":"))  # noqa: E731  (ASCII only, safe in SQL)
        p_rows.append("(" + ", ".join(sql_str(v) for v in (
            citizenid, cid, lic, f"{first} {last}", j({"cash": money["money"], "bank": money["bank"], "crypto": 0,
                                                       "black_money": money["black_money"]}),
            j(charinfo), j(job_json), j(gang_json), j(pos), j(meta), inv_json)) + ")")
        m_rows.append("(" + ", ".join(sql_str(v) for v in (raw, citizenid, lic)) + ")")
        stats["users"] += 1

    v_rows, unknown_models, v_skipped = [], {}, 0
    for v in vehicles:
        owner = str(v.get("owner") or "")
        if owner not in ident_map:
            v_skipped += 1
            continue
        props = read_json(v.get("vehicle"), {})
        props = props if isinstance(props, dict) else {}
        model_hash = int(props.get("model") or 0) & 0xFFFFFFFF
        model = veh_map.get(model_hash) or hashes.get(model_hash)
        if not model:
            model = f"unknown_{model_hash}"
            unknown_models[model_hash] = unknown_models.get(model_hash, 0) + 1
        plate = str(v.get("plate") or props.get("plate") or "").strip()
        garage = v.get("parking") or v.get("garage_id") or v.get("garage") or a.default_garage
        state = 2 if v.get("pound") else (1 if v.get("stored") in (1, True, "1", None) else 0)
        _, lic = esx_split_identifier(owner)
        cols = (lic, ident_map[owner], model, str(signed32(model_hash)), json.dumps(props, separators=(",", ":")), plate,
                garage, int(float(props.get("fuelLevel") or 100)), float(props.get("engineHealth") or 1000.0),
                float(props.get("bodyHealth") or 1000.0), state)
        v_rows.append(
            "INSERT INTO `player_vehicles` (`license`,`citizenid`,`vehicle`,`hash`,`mods`,`plate`,`garage`,`fuel`,"
            "`engine`,`body`,`state`) SELECT " + ", ".join(sql_str(c) for c in cols) +
            f" FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM `player_vehicles` WHERE `plate` = {sql_str(plate)} "
            f"AND `citizenid` = {sql_str(ident_map[owner])});")

    os.makedirs(a.out, exist_ok=True)
    path = os.path.join(a.out, "esx-to-uq.sql")
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("-- ESX -> UniqCore data migration\n")
        fh.write(f"-- Generated {datetime.datetime.now().isoformat(timespec='seconds')} from {os.path.basename(a.dump)}\n")
        fh.write("-- BACK UP FIRST: mysqldump -u USER -p --routines DATABASE > before-uniqcore.sql\n")
        fh.write("-- Run sql/install.sql first. Safe to run more than once (existing rows are kept).\n")
        fh.write("-- The old `users` / `owned_vehicles` tables are not touched.\n\n")
        fh.write("START TRANSACTION;\n\n")
        fh.write("CREATE TABLE IF NOT EXISTS `uq_esx_map` (\n  `esx_identifier` varchar(100) NOT NULL,\n"
                 "  `citizenid` varchar(50) NOT NULL,\n  `license` varchar(100) DEFAULT NULL,\n"
                 "  PRIMARY KEY (`esx_identifier`),\n  KEY `citizenid` (`citizenid`)\n) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;\n\n")
        for i in range(0, len(m_rows), 200):
            fh.write("INSERT IGNORE INTO `uq_esx_map` (`esx_identifier`,`citizenid`,`license`) VALUES\n"
                     + ",\n".join(m_rows[i:i + 200]) + ";\n\n")
        cols = "`citizenid`,`cid`,`license`,`name`,`money`,`charinfo`,`job`,`gang`,`position`,`metadata`,`inventory`"
        for i in range(0, len(p_rows), 100):
            fh.write(f"INSERT IGNORE INTO `players` ({cols}) VALUES\n" + ",\n".join(p_rows[i:i + 100]) + ";\n\n")
        for stmt in v_rows:
            fh.write(stmt + "\n")
        fh.write("\nCOMMIT;\n")

    print(f"\nESX database check: {a.dump}")
    print(f"  characters: {stats['users']} | vehicles: {len(v_rows)} (skipped {v_skipped}: owner not in users)")
    print(f"  migration script: {path}")
    if stats["non_license"]:
        print(f"  {stats['non_license']} identifiers are not license: ones (steam: ...). UniqCore logs in with the rockstar "
              "license - those players will not find their character. Map them first.")
    if stats["dropped_items"]:
        top = ", ".join(f"{n} x{c}" for n, c in sorted(stats["dropped_items"].items(), key=lambda kv: -kv[1])[:8])
        print(f"  items not in UniqCore ({len(stats['dropped_items'])} kinds, dropped from inventories): {top}")
        print("    -> run esx-items first, or give --item-map FILE.json {\"esx_name\": \"uq_name\"}")
    if stats["jobs_unknown"]:
        top = ", ".join(f"{n} x{c}" for n, c in sorted(stats["jobs_unknown"].items(), key=lambda kv: -kv[1])[:8])
        print(f"  jobs not in UniqCore: {top}")
        print("    -> run esx-jobs --install first, otherwise these players start as unemployed")
    if unknown_models:
        top = ", ".join(f"{h} x{c}" for h, c in sorted(unknown_models.items(), key=lambda kv: -kv[1])[:8])
        print(f"  vehicle models not in UniqCore ({len(unknown_models)}): {top}")
        print("    -> add them to uq-core/shared/vehicles.lua or give --vehicle-map FILE.json {\"hash\": \"spawnname\"}")

    if a.rewrite:
        rewrite_dump(a, ident_map)
    else:
        print("  Other ESX tables that store identifiers (billing, user_licenses, addon_account_data, ...):\n"
              "  add --rewrite NEW.sql to write a copy of the dump with identifiers replaced by citizenids.")
    print("  Backup first:  mysqldump -u USER -p --routines DATABASE > before-uniqcore.sql")
    return 0


ESX_ID_TABLES = ["billing", "user_licenses", "addon_account_data", "addon_inventory_items", "datastore_data",
                 "owned_properties", "society_money"]


def rewrite_dump(a, ident_map):
    targets = set(a.rewrite_tables or ESX_ID_TABLES)
    rx = re.compile(r"'((?:char\d+:)?(?:license2?:|steam:|fivem:|discord:)?[0-9A-Za-z]{10,64})'")
    lookup = dict(ident_map)
    by_bare = {}
    for raw, cid in ident_map.items():
        by_bare.setdefault(esx_split_identifier(raw)[1], set()).add(cid)
        by_bare.setdefault(re.sub(r"^char\d+:", "", raw), set()).add(cid)
    for bare, cids in by_bare.items():
        if len(cids) == 1 and bare not in lookup:  # only when one character uses this license
            lookup[bare] = next(iter(cids))
    os.makedirs(os.path.dirname(os.path.abspath(a.rewrite)), exist_ok=True)
    changed, cur = {}, None
    with open(a.dump, encoding="utf-8", errors="replace", newline="") as src, \
            open(a.rewrite, "w", encoding="utf-8", newline="") as dst:
        for line in src:
            m = _INS.match(line)
            if m:
                cur = m.group(1)
            if cur in targets:
                def repl(mm):
                    cid = lookup.get(mm.group(1))
                    if cid:
                        changed[cur] = changed.get(cur, 0) + 1
                        return f"'{cid}'"
                    return mm.group(0)
                line = rx.sub(repl, line)
            if cur and line.rstrip().endswith(";"):
                cur = None
            dst.write(line)
    print(f"  Rewritten copy of the dump: {a.rewrite}")
    for t, n in sorted(changed.items()):
        print(f"    {t:26} {n:>6} identifiers -> citizenid")
    if not changed:
        print("    (no identifiers found in: " + ", ".join(sorted(targets)) + ")")
    print("  Tables are only rewritten when listed (default: " + ", ".join(ESX_ID_TABLES) +
          "); add more with --rewrite-tables.")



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


    s = sp.add_parser("esx-scan", help="scan ESX resources for compatibility with the es_extended bridge")
    s.add_argument("path", help="server folder or resources folder")
    s.add_argument("--html", metavar="FILE")
    s.add_argument("--json", metavar="FILE")
    s.add_argument("--all", action="store_true", help="also list resources that are fine")
    s.add_argument("--max-issues", type=int, default=6)
    s.set_defaults(fn=cmd_esx_scan)

    s = sp.add_parser("esx-cfg", help="rewrite an ESX server.cfg")
    s.add_argument("path")
    s.add_argument("--write", action="store_true")
    s.set_defaults(fn=cmd_esx_cfg)

    s = sp.add_parser("esx-jobs", help="ESX jobs / job_grades -> UniqCore jobs file")
    s.add_argument("dump", help="mysqldump .sql file of the ESX database")
    s.add_argument("--out", default="uq-migration")
    s.add_argument("--install", metavar="UQ_CORE_DIR", help="copy into uq-core/shared and patch fxmanifest.lua")
    s.add_argument("--no-skip-existing", dest="skip_existing", action="store_false",
                   help="also write jobs that UniqCore already has")
    s.add_argument("--boss-grade", nargs="+", default=["boss"], metavar="NAME", help="grade names that are boss grades")
    s.add_argument("--leo", nargs="+", default=["police", "sheriff", "bcso"], metavar="JOB", help="jobs with type 'leo'")
    s.add_argument("--ems", nargs="+", default=["ambulance", "ems"], metavar="JOB", help="jobs with type 'ems'")
    s.set_defaults(fn=cmd_esx_jobs)

    s = sp.add_parser("esx-items", help="ESX items -> UniqCore items file")
    s.add_argument("dump")
    s.add_argument("--out", default="uq-migration")
    s.add_argument("--install", metavar="UQ_CORE_DIR", help="copy into uq-core/shared and patch fxmanifest.lua")
    s.add_argument("--weight-scale", type=int, default=1000, help="ESX weight -> grams (default 1000)")
    s.set_defaults(fn=cmd_esx_items)

    s = sp.add_parser("esx-db", help="ESX users / owned_vehicles -> UniqCore players / player_vehicles")
    s.add_argument("dump")
    s.add_argument("--out", default="uq-migration")
    s.add_argument("--nationality", default="Unknown")
    s.add_argument("--default-garage", default="pillboxgarage")
    s.add_argument("--item-map", metavar="FILE.json", help='{"esx_item": "uq_item"}')
    s.add_argument("--vehicle-map", metavar="FILE.json", help='{"model hash": "spawnname"} for addon vehicles')
    s.add_argument("--rewrite", metavar="NEW.sql", help="write a copy of the dump with identifiers replaced by citizenids")
    s.add_argument("--rewrite-tables", nargs="+", metavar="TABLE", help="tables to rewrite (default: well-known ESX tables)")
    s.set_defaults(fn=cmd_esx_db)

    a = ap.parse_args()
    sys.exit(a.fn(a) or 0)


if __name__ == "__main__":
    main()
