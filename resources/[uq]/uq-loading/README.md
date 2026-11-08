# uq-loading

Loading screen for UniqCore (it `provide`s `qb-loading`): rotating tips, default keybinds, download details, a progress bar driven by the cfx loadscreen events,
background music and an optional video background.

![uq-loading](preview.png)

Settings panel:

![uq-loading settings](preview-settings.png)

<sub>Previews are rendered in a headless browser from the committed build (`python3 tools/ui-preview.py uq-loading`).</sub>

## Customize
Everything a server owner edits lives in `web/src/lib/content.ts`: server name, logo, music, tips, keybinds (page 1 / page 2), the texts of the panels and the
background (`BACKGROUND = 'image'` or `'video'`). Replace the files in `assets/` (image, video, audio, logo) and run `npm run build` in `web/`.

* `loadscreen_manual_shutdown` is on: `uq-multicharacter` / `uq-core` close the screen with `ShutdownLoadingScreenNui()` once the player is ready, as before.
* The loadscreen runs before the player has a UniqCore theme, so it uses the default `ui/kit` colors (no `/uitheme`).
* Fonts and icons are bundled, nothing is loaded from a CDN.

## NUI development
Shared tokens and hooks come from `ui/kit` (see [docs/UI.md](../../../docs/UI.md)).
`cd web && npm i && npm run dev` (browser demo), `npm run build` writes `../html` (committed, no build step on the server).
