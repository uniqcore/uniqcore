#!/usr/bin/env python3
"""
Checks the Lua <-> NUI contract of a resource that has a web/ folder built on the UniqCore UI kit.

  * every SendNUIMessage({ action = '...' }) (or { response = '...' } for qb-target style messages) in the resource's Lua files must be handled in web/src
  * every RegisterNUICallback('...') in the resource's Lua files must be called from web/src (fetchNui)
  * every action / callback the React code uses should exist in the Lua code (reported as a warning)

The theme plumbing from uq-ui ('uq:getTheme', 'uq:theme') lives outside the resource and is ignored.
Exit code 1 when something the Lua side relies on is not handled in the UI.

Usage: python3 tools/check-nui-contract.py uq-streetraces [uq-progressbar ...]
       (names are resolved inside resources/[uq]; a path to a resource folder works too)
"""
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
RES_DIR = os.path.join(ROOT, 'resources', '[uq]')
THEME = {'uq:getTheme', 'uq:theme'}

SEND = re.compile(r'SendNUIMessage\s*\(\s*\{(.*?)\}\s*\)', re.S)
ACTION_LIT = re.compile(r'\b(?:action|response)\s*=\s*[\'"]([^\'"]+)[\'"]')
TYPE_LIT = re.compile(r'\btype\s*=\s*[\'"]([^\'"]+)[\'"]')  # legacy messages tagged with `type` (only used when there is no action / response)
ACTION_ANY = re.compile(r'\b(?:action|response)\s*=\s*([^\s,}]+)')
CALLBACK = re.compile(r'RegisterNUICallback\s*\(\s*[\'\"]([^\'\"]+)[\'\"]', re.I)
LITERAL = re.compile(r'[\'"`]([^\'"`\n]+)[\'"`]')


def read_files(folder, exts, skip=('node_modules', 'html', 'dist')):
    for base, dirs, files in os.walk(folder):
        dirs[:] = [d for d in dirs if d not in skip]
        for name in files:
            if name.endswith(exts):
                path = os.path.join(base, name)
                with open(path, encoding='utf-8', errors='ignore') as fh:
                    yield path, fh.read()


def check(resource):
    path = resource if os.path.isdir(resource) else os.path.join(RES_DIR, resource)
    name = os.path.basename(os.path.normpath(path))
    src = os.path.join(path, 'web', 'src')
    if not os.path.isdir(src):
        print(f'{name}: no web/src folder'); return False

    actions, dynamic, callbacks = set(), [], set()
    for file, text in read_files(path, ('.lua',)):
        for body in SEND.findall(text):
            lit = ACTION_LIT.search(body)
            if lit: actions.add(lit.group(1))
            elif TYPE_LIT.search(body): actions.add(TYPE_LIT.search(body).group(1))
            else:
                any_ = ACTION_ANY.search(body)
                dynamic.append(f'{os.path.relpath(file, path)}: action = {any_.group(1) if any_ else "?"}')
        callbacks.update(CALLBACK.findall(text))

    literals = set()
    for _, text in read_files(src, ('.ts', '.tsx')):
        literals.update(LITERAL.findall(text))

    ok = True
    print(f'{name}: {len(actions)} NUI message(s), {len(callbacks)} NUI callback(s) in Lua')
    for a in sorted(actions):
        found = a in literals
        ok &= found
        print(f'  {"ok     " if found else "MISSING"} message  {a}')
    for c in sorted(callbacks):
        found = c in literals
        ok &= found
        print(f'  {"ok     " if found else "MISSING"} callback {c}')
    for d in dynamic:
        print(f'  CHECK   dynamic action name, verify by hand: {d}')

    # UI side: strings passed to useNuiEvent / useNuiMessage / fetchNui that Lua never uses
    used = set()
    for _, text in read_files(src, ('.ts', '.tsx')):
        used.update(re.findall(r'(?:useNuiEvent|useNuiMessage|useNuiResponse|useNuiType)(?:<[^()]*>)?\(\s*[\'"]([^\'"]+)[\'"]', text))
        used.update(re.findall(r'fetchNui(?:<[^()]*>)?\(\s*[\'"]([^\'"]+)[\'"]', text))
    for u in sorted(used - actions - callbacks - THEME):
        print(f'  warn    UI uses "{u}" but the Lua code of this resource never sends or registers it')
    print(f'  => {"OK" if ok else "FAILED"}')
    return ok


if __name__ == '__main__':
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    results = [check(r) for r in sys.argv[1:]]
    sys.exit(0 if all(results) else 1)
