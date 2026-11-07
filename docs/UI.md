# UniqCore UI

UniqCore ships a shared NUI kit so every script looks the same and follows one player-controlled theme.

```
ui/
  kit/        @uq/kit: tokens, base styles, Tailwind preset, NUI hooks, theme hook (consumed as source)
  template/   starting point for a new script NUI (copy it to resources/[uq]/<script>/web)
resources/[uq]/
  uq-ui/            core theme resource (stores the theme, broadcasts changes)
  uq-progressbar/   first script built on the kit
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
