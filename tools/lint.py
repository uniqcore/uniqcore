#!/usr/bin/env python3
"""
Lint helper for UniqCore.

FiveM's Lua (Cfx Lua 5.4 / grit) accepts syntax that stock Lua 5.4 and luacheck do not:
  * compound assignment:   x += 1
  * hash literals:         `adder`  (compiled to joaat("adder"))
  * safe navigation:       a?.b / a?[b]  (rewritten to a.b / a[b] for linting only)
This script copies every .lua file to a temp folder with those two constructs rewritten, then runs luacheck
on the copy with the repository's .luacheckrc. Line numbers are preserved.

Usage: python3 tools/lint.py [luacheck-binary] [extra luacheck args...]
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_DIRS = ['resources']
SKIP_DIRS = {'node_modules', '.git', 'dist', 'build'}
SKIP_FILES = {'entity.lua'}  # huge generated hash table in uq-adminmenu

INLINE_COMPOUND = re.compile(r'([A-Za-z_][\w\.\[\]\'"]*)\s*([-+*/%])=\s*(.+?)(?=\s+(?:end|else|elseif|until)\b|\s*;|\s*--|\s*$)')


def code_segments(line):
    """Split a line into (is_code, text) parts so string literals and comments are left untouched."""
    parts, buf, quote, i = [], '', None, 0
    while i < len(line):
        c = line[i]
        if quote:
            buf += c
            if c == '\\' and i + 1 < len(line):
                buf += line[i + 1]
                i += 1
            elif c == quote:
                parts.append((False, buf))
                buf, quote = '', None
        elif c in ('"', "'"):
            if buf:
                parts.append((True, buf))
            buf, quote = c, c
        elif line.startswith('--', i):
            if buf:
                parts.append((True, buf))
            parts.append((False, line[i:]))
            return parts
        else:
            buf += c
        i += 1
    if buf:
        parts.append((quote is None, buf))
    return parts


def convert_code(text):
    text = HASH.sub(lambda h: f'joaat("{h.group(1)}")', text)
    text = text.replace('?.', '.').replace('?[', '[')
    return INLINE_COMPOUND.sub(lambda m: f'{m.group(1)} = {m.group(1)} {m.group(2)} ({m.group(3)})', text)


LINE_COMPOUND = re.compile(r'^(\s*)([A-Za-z_][\w\.\[\]\'"]*)\s*([-+*/%])=\s*(.+?)(\s*(?:--.*)?)$')


def convert(line):
    m = LINE_COMPOUND.match(line)
    if m:
        indent, target, op, value, tail = m.groups()
        line = f'{indent}{target} = {target} {op} ({value}){tail}'
    return ''.join(convert_code(t) if is_code else t for is_code, t in code_segments(line))


HASH = re.compile(r'`([^`\n]+)`')


def main():
    args = sys.argv[1:]
    binary = args[0] if args and not args[0].startswith('-') else 'luacheck'
    extra = args[1:] if args and not args[0].startswith('-') else args

    tmp = tempfile.mkdtemp(prefix='uqlint-')
    try:
        count = 0
        for src in SRC_DIRS:
            for root, dirs, files in os.walk(os.path.join(ROOT, src)):
                dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
                for f in files:
                    if not f.endswith('.lua') or f in SKIP_FILES:
                        continue
                    path = os.path.join(root, f)
                    rel = os.path.relpath(path, ROOT)
                    dest = os.path.join(tmp, rel)
                    os.makedirs(os.path.dirname(dest), exist_ok=True)
                    with open(path, encoding='utf-8', errors='replace') as fh:
                        lines = fh.read().split('\n')
                    with open(dest, 'w', encoding='utf-8') as out:
                        out.write('\n'.join(convert(l) for l in lines))
                    count += 1
        shutil.copy(os.path.join(ROOT, '.luacheckrc'), os.path.join(tmp, '.luacheckrc'))
        print(f'lint: {count} lua files prepared')
        result = subprocess.run([binary, 'resources', '--no-color', '--codes'] + extra, cwd=tmp)
        return result.returncode
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == '__main__':
    sys.exit(main())
