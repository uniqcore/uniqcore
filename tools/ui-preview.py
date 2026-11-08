#!/usr/bin/env python3
"""
Renders the preview images of a UniqCore NUI resource (the ones used in the resource README).

It serves the committed build (resources/[uq]/<resource>/html) on localhost, opens it in headless Chrome at
1920x1080, plays the NUI messages from web/preview.json exactly like the game would (window "message" events),
waits, and saves a cropped screenshot. NUI pages are transparent in game, so a neutral dark backdrop is painted
behind them for the screenshot; nothing of that backdrop is part of the resource.

    pip install playwright          # only the Python package; the browser below is used instead of a download
    python3 tools/ui-preview.py uq-progressbar [uq-streetraces ...]
    CHROME_PATH=/path/to/chrome python3 tools/ui-preview.py uq-progressbar

web/preview.json:
{
  "shots": [
    {
      "file": "preview.png",                      // written next to the README of the resource
      "ui": "uq-menu",                            // optional: render the build of another resource (scripts that use uq-menu / uq-input and have no NUI of their own)
      "theme": { "brand": "#ff3b4e", "radius": 0.5, "condensed": true },   // optional, sent like uq-ui does
      "steps": [ { "after": 400, "message": { "action": "...", "data": {} } } ],   // "after" = ms since previous step
      "click": "button.x",                        // optional CSS selector to click after the steps
      "wait": 3000,                               // ms to wait after the last step before the screenshot
      "selector": "#root > div",                  // element to crop around
      "pad": 36,                                  // px around the element
      "scale": 2                                  // optional device scale factor (1 = smaller files for full-screen shots)
    }
  ]
}
"""
import functools
import http.server
import json
import os
import shutil
import sys
import threading

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
RES_DIR = os.path.join(ROOT, 'resources', '[uq]')

BACKDROP = """
html { min-height: 100vh; background-color: #0d1018 !important; background-image:
  radial-gradient(ellipse 70% 50% at 50% 115%, #34425f 0%, rgba(52,66,95,0) 70%),
  linear-gradient(165deg, #1a2030 0%, #0d1018 100%) !important; }
"""


def find_chrome():
    for candidate in (os.environ.get('CHROME_PATH'), shutil.which('google-chrome'), shutil.which('chromium'),
                      shutil.which('chromium-browser'), shutil.which('chrome')):
        if candidate and os.path.exists(candidate):
            return candidate
    sys.exit('No Chrome/Chromium found. Set CHROME_PATH.')


class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args, **kwargs):
        pass


def serve(folder):
    handler = functools.partial(QuietHandler, directory=folder)
    server = http.server.ThreadingHTTPServer(('127.0.0.1', 0), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server


def render(resource, browser):
    path = resource if os.path.isdir(resource) else os.path.join(RES_DIR, resource)
    name = os.path.basename(os.path.normpath(path))
    html, config = os.path.join(path, 'html'), os.path.join(path, 'web', 'preview.json')
    if not os.path.isfile(config):
        print(f'{name}: needs web/preview.json'); return False
    with open(config, encoding='utf-8') as fh:
        shots = json.load(fh)['shots']
    # a shot can name another resource ("ui") whose build is rendered instead of the resource's own html/
    folders = {shot.get('ui'): os.path.join(RES_DIR, shot['ui']) if shot.get('ui') else path for shot in shots}
    if any(not os.path.isfile(os.path.join(folder, 'html', 'index.html')) for folder in folders.values()):
        print(f'{name}: needs html/index.html (build it) of every resource that is rendered'); return False

    servers = {ui: serve(folder) for ui, folder in folders.items()}
    try:
        for shot in shots:
            server = servers[shot.get('ui')]
            page = browser.new_page(viewport={'width': 1920, 'height': 1080}, device_scale_factor=shot.get('scale', 2))
            errors = []
            page.on('pageerror', lambda e: errors.append(str(e)))
            page.goto(f'http://127.0.0.1:{server.server_address[1]}/html/index.html')
            page.add_style_tag(content=BACKDROP)
            page.evaluate('document.fonts.ready')
            page.wait_for_timeout(300)
            post = 'm => window.dispatchEvent(new MessageEvent("message", { data: m }))'
            if shot.get('theme'):
                page.evaluate(post, {'action': 'uq:theme', 'data': shot['theme']})
            for step in shot['steps']:
                page.wait_for_timeout(step.get('after', 0))
                page.evaluate(post, step['message'])
            if shot.get('click'):
                page.click(shot['click'])
            page.wait_for_timeout(shot.get('wait', 500))
            box = page.locator(shot['selector']).first.bounding_box()
            if not box:
                print(f'{name}: selector {shot["selector"]!r} not found for {shot["file"]}'); page.close(); return False
            pad = shot.get('pad', 32)
            clip = {'x': max(0, box['x'] - pad), 'y': max(0, box['y'] - pad),
                    'width': box['width'] + 2 * pad, 'height': box['height'] + 2 * pad}
            out = os.path.join(path, shot['file'])
            page.screenshot(path=out, clip=clip)
            page.close()
            print(f'{name}: {shot["file"]} ({os.path.getsize(out) // 1024} KB){"  JS ERRORS: " + "; ".join(errors) if errors else ""}')
            if errors:
                return False
    finally:
        for server in servers.values():
            server.shutdown()
    return True


if __name__ == '__main__':
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    from playwright.sync_api import sync_playwright
    with sync_playwright() as p:
        browser = p.chromium.launch(executable_path=find_chrome(), args=['--no-sandbox'])
        ok = all([render(r, browser) for r in sys.argv[1:]])
        browser.close()
    sys.exit(0 if ok else 1)
