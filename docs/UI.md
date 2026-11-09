# UniqCore UI

UniqCore ships a shared NUI kit so every script looks the same and follows one player-controlled theme.

```
ui/
  kit/        @uq/kit: tokens, base styles, Tailwind preset, NUI hooks, theme hook (consumed as source)
  template/   starting point for a new script NUI (copy it to resources/[uq]/<script>/web)
resources/[uq]/
  uq-ui/            core theme resource (stores the theme, broadcasts changes)
  uq-progressbar/   first script built on the kit
  uq-streetraces/, uq-menu/, uq-input/, uq-scoreboard/, uq-target/, uq-radialmenu/, uq-hud/, uq-loading/, uq-spawn/, uq-fuel/, uq-garages/, uq-banking/, uq-doorlock/, uq-vehiclesales/, uq-lapraces/, uq-mechanicjob/, uq-bankrobbery/, uq-storerobbery/, uq-taxijob/, uq-core/ (notifications, draw text), uq-multicharacter/, uq-radio/, uq-hotdogjob/, uq-policejob/ (security cameras, helicopter camera HUD, fingerprint scanner), uq-vehiclekeys/, uq-houses/ (contract, front door camera, decoration menu)   ported to the kit (preview images in their README)
  uq-adminmenu/, uq-ambulancejob/   no visible UI: their NUI page is only a bridge (clipboard copy / Medal clip request), nothing to port
  uq-vehicleshop/   uses uq-menu / uq-input (no NUI of its own), preview images of its menus in the README
```

## Theme (uq-ui)

Each player has one theme: brand color, corner radius and display font. It is stored in the client KVP
and broadcast to every NUI that opted in.

| Command | Effect |
| --- | --- |
| `/uitheme #ff3b4e` | set the brand color |
| `/uitheme #6366f1 0.5` | brand color + corner radius (0 to 1 rem) |
| `/uitheme reset` | defaults |

Exports (client): `GetTheme()`, `SetTheme({ brand, radius, condensed })`, `ResetTheme()`.
Event (client): `uq-ui:themeChanged`.

The secondary color, the readable text color on top of the brand color and the alpha variants are derived from
the single brand color, so a theme is just three values.

## Adding the theme to a script

1. `fxmanifest.lua`: `client_script '@uq-ui/shared/theme.lua'`
2. NUI: call `useTheme()` once in `App.tsx`.
3. Style with the token classes: `bg-brand`, `text-brand`, `text-on`, `rounded-uq`, `font-display`, `bg-g7`, `border-g5`.

Scripts that do not opt in are not affected.

## Building a new NUI script

```bash
cp -r ui/template "resources/[uq]/<script>/web"
cd "resources/[uq]/<script>/web" && npm install
npm run dev      # browser preview with fake NUI messages (debugData)
npm run build    # writes ../html, commit it: servers do not run npm
```

The `web/` folder must stay exactly two levels below the resource and the resource inside `resources/[uq]/`,
because `vite.config.ts`, `tailwind.config.js` and `tsconfig.json` reference `ui/kit` as `../../../../ui/kit`.

## Porting an existing script UI

Keep the Lua side untouched: the callback names and message formats are the contract with the rest of the framework.

- Lua that sends `SendNUIMessage({ action = 'x', data = {...} })`: use `useNuiEvent('x', data => ...)`.
- Lua that sends the fields next to the action (`SendNUIMessage({ action = 'x', racers = 3 })`): use `useNuiMessage('x', msg => ...)`.
- Lua that tags the message with `response` instead of `action` (`SendNUIMessage({ response = 'x', data = ... })`, qb-target style): use `useNuiResponse('x', msg => ...)`.
- Lua that tags the message with `type` instead (`SendNUIMessage({ type = 'x', ... })`, qb-radio / qb-policejob style): use `useNuiType('x', msg => ...)`.
- `python3 tools/check-nui-contract.py <resource>` fails when a message or NUI callback of the Lua code has no counterpart in `web/src`.
- Add `client_script '@uq-ui/shared/theme.lua'` to the manifest and call `useTheme()` once.

## Preview images

Every ported resource gets preview images in its README. Describe the shots in `web/preview.json` (NUI messages to play, what to crop)
and run `python3 tools/ui-preview.py <resource>` (a shot can set `"ui": "uq-menu"` / `"uq-input"` to render another resource's build, for scripts that have no NUI of their own). It renders the committed build in headless Chrome on a mock background and writes the
PNGs next to the README. Needs `pip install playwright` (the installed Chrome/Chromium is used, set `CHROME_PATH` if it is not found).
Rebuild (`npm run build`) before re-rendering after a UI change.
In `fxmanifest.lua`:

```lua
ui_page 'html/index.html'
files { 'html/index.html', 'html/**/*' }
```

## Rules for FiveM NUI

- No `backdrop-filter` / `backdrop-blur` (the game is not a browser backdrop; it does not work). The Tailwind preset disables it.
- Animate `transform` and `opacity` only. Avoid animating `width`/`height`.
- Use `rem` for sizes (the kit scales `html` by screen height, 1080p = 16px).
- Fonts are bundled (`@uq/kit/fonts`), never loaded from a CDN.
- Build target is `chrome103`. Check your CEF version in-game: F8, `nui_devtools`, `navigator.userAgent`.
