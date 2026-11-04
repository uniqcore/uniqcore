import os, re, sys

ROOT   = sys.argv[1]
PREFIX = "uq"
NAME   = "UQCore"

RULES = [
    (re.compile(r"QBCORE"), NAME.upper()),
    (re.compile(r"QBCore"), NAME),
    (re.compile(r"qbcore"), NAME.lower()),
    (re.compile(r"\[qb\]"), f"[{PREFIX}]"),
    (re.compile(r"(?<![A-Za-z0-9])qb([-_])"), PREFIX + r"\1"),
    (re.compile(r"(?<![A-Za-z0-9])QB([-_])"), PREFIX.upper() + r"\1"),
    (re.compile(r"(?<![A-Za-z0-9])QB(?=[A-Z][a-z])"), PREFIX.upper()),
]
SKIP_DIRS  = {".git", "node_modules"}
SKIP_FILES = {"LICENSE", "LICENSE.md", "LICENSE.txt", "COPYING"}
BIN_EXT = {".png",".jpg",".jpeg",".gif",".webp",".ogg",".mp3",".wav",".ttf",".woff",".woff2",
           ".ytd",".ydr",".yft",".ydd",".ytyp",".ymap",".ybn",".dll",".exe",".zip",".dds",".otf",".ico",".mp4",".webm"}

def sub(s):
    for rx, rep in RULES:
        s = rx.sub(rep, s)
    return s

changed = 0
for d, dirs, files in os.walk(ROOT):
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
            open(p, "w", encoding="utf-8", newline="").write(n); changed += 1

renamed = 0
for d, dirs, files in os.walk(ROOT, topdown=False):
    for name in files + dirs:
        if name in SKIP_FILES:
            continue
        new = sub(name)
        if new != name:
            os.rename(os.path.join(d, name), os.path.join(d, new)); renamed += 1
print("content changed:", changed, "| renamed:", renamed)
