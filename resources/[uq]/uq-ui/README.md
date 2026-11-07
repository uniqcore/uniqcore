# uq-ui

UniqCore core UI settings. Stores one global theme per player (brand color, corner radius, display font) and
broadcasts it to every UniqCore NUI, so all scripts follow the player's personalization.

- `/uitheme #ff3b4e [radius]` set the brand color (and optional radius 0-1)
- `/uitheme reset` restore defaults
- Exports: `GetTheme()`, `SetTheme({ brand, radius, condensed })`, `ResetTheme()`
- Event: `uq-ui:themeChanged` (client)

## Using the theme in a script
1. `fxmanifest.lua`: `client_script '@uq-ui/shared/theme.lua'`
2. In the NUI, copy `uq-progressbar/web/src/kit/useTheme.ts` and call `useTheme()` once in `App.tsx`.
3. Style with the token classes (`bg-brand`, `text-brand`, `rounded-uq`, `font-display`).
