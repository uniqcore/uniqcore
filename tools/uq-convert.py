#!/usr/bin/env python3
"""
uq-convert - convert a third-party QBCore resource to UniqCore naming.

Most QBCore scripts already work unchanged thanks to the compatibility layer
(see docs/MIGRATION.md). Use this tool only when you want a native UniqCore
resource (for example before redistributing it, or when a script misbehaves).

Usage:
    python tools/uq-convert.py PATH [--dry-run] [--backup]

PATH can be a single resource or a folder containing many resources.
LICENSE files are never modified (GPL-3.0 notices must stay intact).
"""
import argparse, os, re, shutil, sys

RULES = [
    (re.compile(r"QBCORE"), "UQCORE"),
    (re.compile(r"QBCore"), "UQCore"),
    (re.compile(r"qbcore"), "uqcore"),
    (re.compile(r"\[qb\]"), "[uq]"),
    (re.compile(r"(?<![A-Za-z0-9])qb([-_])"), r"uq\1"),
    (re.compile(r"(?<![A-Za-z0-9])QB([-_])"), r"UQ\1"),
    (re.compile(r"(?<![A-Za-z0-9])QB(?=[A-Z][a-z])"), "UQ"),
]
SKIP_DIRS = {".git", "node_modules"}
SKIP_FILES = {"LICENSE", "LICENSE.md", "LICENSE.txt", "COPYING"}
BIN_EXT = {".png", ".jpg", ".jpeg", ".gif", ".webp", ".ogg", ".mp3", ".wav", ".ttf", ".woff", ".woff2",
           ".ytd", ".ydr", ".yft", ".ydd", ".ytyp", ".ymap", ".ybn", ".dll", ".exe", ".zip", ".dds",
           ".otf", ".ico", ".mp4", ".webm"}


def sub(text):
    for rx, rep in RULES:
        text = rx.sub(rep, text)
    return text


def main():
    ap = argparse.ArgumentParser(description="Convert QBCore resources to UniqCore naming")
    ap.add_argument("path")
    ap.add_argument("--dry-run", action="store_true", help="show what would change, write nothing")
    ap.add_argument("--backup", action="store_true", help="copy PATH to PATH.bak before converting")
    a = ap.parse_args()
    root = a.path.rstrip("/\\")
    if not os.path.isdir(root):
        sys.exit(f"Not a directory: {root}")
    if a.backup and not a.dry_run:
        shutil.copytree(root, root + ".bak")

    changed, renamed = [], []
    for d, dirs, files in os.walk(root):
        dirs[:] = [x for x in dirs if x not in SKIP_DIRS]
        for f in files:
            if f in SKIP_FILES or os.path.splitext(f)[1].lower() in BIN_EXT:
                continue
            p = os.path.join(d, f)
            try:
                t = open(p, encoding="utf-8", newline="").read()
            except (UnicodeDecodeError, PermissionError):
                continue
            n = sub(t)
            if n != t:
                changed.append(p)
                if not a.dry_run:
                    open(p, "w", encoding="utf-8", newline="").write(n)

    if not a.dry_run:
        for d, dirs, files in os.walk(root, topdown=False):
            for name in files + dirs:
                if name in SKIP_FILES:
                    continue
                new = sub(name)
                if new != name:
                    os.rename(os.path.join(d, name), os.path.join(d, new))
                    renamed.append(os.path.join(d, name))
    else:
        for d, dirs, files in os.walk(root):
            for name in files + dirs:
                if name not in SKIP_FILES and sub(name) != name:
                    renamed.append(os.path.join(d, name))

    mode = "would change" if a.dry_run else "changed"
    print(f"{mode} {len(changed)} files, {'would rename' if a.dry_run else 'renamed'} {len(renamed)} paths")
    for p in changed[:50]:
        print("  ~", p)
    if len(changed) > 50:
        print(f"  ... and {len(changed) - 50} more")


if __name__ == "__main__":
    main()
