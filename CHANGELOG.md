# Changelog

## Unreleased
- UI: `uq-houses` (purchase contract, front door camera overlay, decoration menu) now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, bundled Barlow, Bootstrap 4, jQuery, Popper and their CDNs removed; the logo is bundled; `ui_page` is still `html/index.html`).
  The Lua side is unchanged: the messages `toggle` / `setupContract` / `frontcam` / `openObjects` / `closeUI` / `objectLoaded` / `buyOption` and all callbacks work as before (Enter places the object, F5 toggles the cursor, Esc leaves decoration mode).
  Differences: Esc only closes the decoration menu while it is open, the buy button now also calls the `HasEnoughMoney` stub (it answers `ok`, the balance is still checked on the server), the contract is a themed panel, and the labels are English only
- UI: `uq-vehiclekeys` key fob now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, bundled Barlow, jQuery from `nui://game` and the Font Awesome CDN removed; the key picture with invisible click areas is replaced by real buttons with icons; `ui_page` is now `html/index.html`, `NUI/` is gone).
  The callbacks `unlock` / `lock` / `trunk` / `engine` / `closui` are unchanged. The only Lua change: the open message is now `{ action = 'open' }` instead of `{ casemenue = 'open' }`. Differences: the fob is no longer draggable, and the labels (Unlock, Lock, Trunk, Engine) are English only
- UI: `uq-policejob` now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, bundled Barlow; Bootstrap 4, jQuery, Popper, Vue 2, Google Fonts CDNs and the unused `tablet-frame.png`, `fingerprint.png` and `vcr-ocd.ttf` removed; `ui_page` is still `html/index.html`).
  The Lua side is unchanged: the messages `enablecam` / `disablecam` (security cameras), `heliopen` / `heliclose` / `heliscan` / `heliupdateinfo` / `disablescan` (helicopter camera HUD), `fingerprintOpen` / `updateFingerprintId` and the callbacks `closeFingerprint` / `doFingerScan` work as before.
  `updatecam`, `updatecamtime` and `fingerprintClose` are still handled although nothing in Lua sends them. Camera and helicopter overlays keep their old layout, texts and colors (fixed, they do not follow the theme). Differences:
  the fingerprint scanner is a themed panel (result, Scan button, close button) instead of the picture of a scanner with invisible click areas, the scan bar of the helicopter HUD empties when the target is lost (`disablescan`, it stayed full until the next scan started),
  Esc only closes the scanner while it is open, and the dead `Databank` code (`databank` / `closedatabank` messages, `closeDatabank` callback, no element and no Lua behind it) is gone
- `ui/kit`: new `useNuiType` hook for legacy Lua that tags messages with `type = '...'`; `tools/check-nui-contract.py` knows it. `THIRD_PARTY.md` no longer lists the files removed by the radio, hotdogjob and policejob ports
- UI: `uq-hotdogjob` stock panel now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, bundled Barlow, jQuery / jQuery UI / Google Fonts CDNs removed, the 2 MB hotdog icon is bundled as a 192 px PNG; `ui_page` is now `html/index.html`).
  The Lua side and its `UpdateUI` message (`IsActive`, `Stock`, `Level`, sent every second while the job is active) are unchanged: stock per quality (A / B / C) as `current / max` for the current level, level and xp, hidden with a fade when the job ends.
  Differences: the panel keeps its last values while it fades out, a level without a max entry shows `?` instead of `undefined`, and the labels (Stock, Level) are English only, as before
- UI: `uq-radio` now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, bundled Barlow, jQuery from `nui://game` and the radio PNG with invisible click areas replaced by real buttons and icons).
  The Lua side, its messages (`{ type = 'open' }` / `{ type = 'close' }`) and the callbacks (`joinRadio`, `leaveRadio`, `volumeUp`, `volumeDown`, `increaseradiochannel`, `decreaseradiochannel`, `poweredOff`, `escape`) are unchanged:
  Enter joins, Esc closes, the panel slides up from the bottom right and back down, the channel field follows the channel Lua answers with after a join / next / previous. Differences:
  the join button is disabled and Enter does nothing while the channel field is empty (the old UI sent it and `joinRadio` raised a Lua error in `Round(nil)`), the field takes focus when the radio opens,
  and the labels (Radio, Channel, Volume, Join, Leave) are English only for now
- `tools/check-nui-contract.py`: Lua messages tagged with `type = '...'` (legacy qb-radio style) are checked too, when the message has no `action` / `response`
- UI: `uq-core` notifications and draw text now have a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, bundled Barlow, Material Icons and Font Awesome Free instead of the Google Fonts / cdnjs CDNs).
  The Lua side, the `notify` message, `DRAW_TEXT` / `CHANGE_TEXT` / `HIDE_TEXT` / `KEY_PRESSED` and the `getNotifyConfig` callback are unchanged: `UQCore.Config.Notify` still sets the position, progress bar and variants
  (`icon` is a Material Icons name or a Font Awesome solid class), `length = 0` still stays on screen, text and caption still accept HTML. Differences: colors follow the theme (primary / error) instead of fixed Material colors,
  a missing or partial notify config falls back to the defaults per field, and a new draw text event cancels the pending steps of the previous one (a `HIDE_TEXT` followed quickly by `DRAW_TEXT` used to hide the new text)
- UI: `uq-taxijob` taxi meter now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, bundled Barlow, jQuery / jQuery UI / Google Fonts CDNs removed; `ui_page` is now `html/index.html`).
  The Lua side, the `openMeter` / `toggleMeter` / `updateMeter` / `resetMeter` messages and the `enableMeter` callback are unchanged: it is still a HUD without NUI focus, `toggleMeter` flips started / stopped and reports it,
  the state survives hiding the meter, price per mile comes from `Config.Meter.defaultPrice`. The old "Started / Stopped" button never had a click handler, so it is now a status badge
- UI: `uq-storerobbery` now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, bundled Barlow, jQuery / GSAP / Google Fonts CDNs and the three external lockpick images removed; the lock is drawn in SVG).
  The Lua side, its messages (`ui`, `openKeypad`, `closeKeypad`, `kekw`) and the callbacks (`success`, `fail`, `exit`, `TryCombination`, `PadLockClose`, `CombinationFail`, `callcops`, `PadLockSuccess`) are unchanged.
  Same rules: the mouse aims the pick, W / A / S / D or the arrows turn the lock, pushing past the sweet spot damages the pick (five hits break it), Esc exits. Differences:
  every lockpick attempt gets a new sweet spot (it used to keep the old one after a failed attempt and kept stale pick / lock angles after a success), the keypad ignores Enter on an empty code
  (it used to hide the keypad without sending anything and left the NUI focus on it), `CombinationFail` is sent only for a wrong code (`false != null` made it fire after every code, including the right one),
  Esc on the keypad no longer throws, Esc in the lockpick always sends `exit` (the old UI kept treating it as a keypad after one had been used), the keypad also takes the keyboard, the lockpick shows the pick durability,
  and the `kekw` easter egg (a meme image from a CDN) is a no-op. The padlock dial is ported too, although nothing in Lua sends `openPadlock` today; its number under the arrow is the one that is checked
- UI: `uq-bankrobbery` thermite minigame now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, bundled Barlow, jQuery / jQuery UI / Font Awesome / Google Fonts CDNs removed).
  The Lua side, the `openThermite` message and the `thermiteclick` / `thermitefailed` / `thermitesuccess` / `closethermite` callbacks are unchanged. Same rules: a pointer sweeps the ring, a click on the dot is a hit
  (same 25 px hit distance as an angle), a miss fails, `amount` hits win, the attempt fails after 15 s (red disc), Esc closes the UI and the pending failure still fires when the 15 s are over.
  Differences: hit detection is computed from the pointer angle instead of DOM positions, the sweep reverses from where the pointer is instead of jumping, the prompt reads "Click" with the number of hits left,
  and the failure / success timer no longer fires a stray `closethermite` after the game has ended
- UI: `uq-mechanicjob` tuner chip now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, bundled Barlow instead of the Google Fonts CDN). The Lua side, the `openTuner` message and the
  `saveTune` / `reset` / `closeTuner` callbacks are unchanged; tabs, fields, ranges and hover descriptions are the same and Reset still closes the tuner. Differences: edits are kept when switching tabs and Save
  sends every edited field of all tabs (the old UI sent only the open tab and dropped edits of the others), out-of-range fields are marked and block Save, empty fields are not sent
- UI: `uq-lapraces` now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, bundled Barlow instead of the Google Fonts CDN, jQuery CDN removed).
  The Lua side and its `Update` message (`creator` / `race`) are unchanged; the editor and race panels show the same values and key hints as before (race panel replaces the editor panel while a race runs)
- UI: `uq-vehicleshop` README now has preview images of its real menus and dialogs (rendered from `uq-menu` / `uq-input`, which it uses and which are on `ui/kit`), replacing the old qb-vehicleshop screenshots. No code change
- `tools/ui-preview.py`: a shot can set `"ui": "<resource>"` to render the build of another resource, for scripts that use `uq-menu` / `uq-input` and have no NUI of their own
- UI: `uq-multicharacter` now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, Vue 2 + Vuetify + SweetAlert2 + axios + Google Fonts / jsDelivr / cdnjs CDNs
  replaced by bundled React, Barlow and Font Awesome 6 Free). The Lua side, its messages (`ui`, `setupCharacters`) and the callbacks the UI used (`setupCharacters`, `removeBlur`, `cDataPed`,
  `selectCharacter`, `removeCharacter`, `createNewCharacter`) are unchanged: loading screen timing, slot / play / delete flow, the validation rules (name length, profanity list, date range)
  and the translated gender value sent to Lua are the same. Differences: validation errors show in the form instead of a SweetAlert popup, the birth date uses the native date input
  instead of the Vuetify picker, empty slots open the registration on click. Lua registers `closeUI` and `disconnectButton` but the old UI never called them either
- UI: `uq-garages` now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, bundled Barlow instead of the Google Fonts CDN, no DOM-building script).
  The Lua side, the `VehicleList` message and the `closeGarage` / `takeOutVehicle` / `takeOutDepo` / `trackVehicle` callbacks are unchanged; the Drive / Out / Depot / Impound / `$price`
  button rules and the fuel / engine / body bars behave as before. The old `qbcore` logo is gone and the list has a close button next to Esc
- `tools/check-nui-contract.py` matches `RegisterNuiCallback` regardless of case (uq-fuel registers its callbacks that way and was reported as having none)
- UI: `uq-fuel` now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, bundled Barlow instead of the system font stack, no DOM scripts).
  The Lua side, its messages (`show`, `hide`, `setLanguage`) and the `close` / `refill` callbacks are unchanged; en / es / nl texts are kept. The tank gauge fills with
  current + selected liters, liters and price stay linked, and both inputs are now clamped to the free capacity of the tank (the old UI only clamped to 100)
- UI: `uq-spawn` now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, Vue 2 + Vuetify + axios + Google Fonts / jsDelivr / cdnjs CDNs replaced by
  bundled React and Barlow). The Lua side, its messages (`showUi`, `setupLocations`, `setupAppartements`) and the `setCam` / `spawnplayer` / `chooseAppa` callbacks are unchanged.
  Same behavior as before: no Esc / close, the confirm button appears once a spawn is selected and the camera preview is only requested for normal spawn points
- UI: `uq-loading` now has a React + Vite + Tailwind NUI on `ui/kit` (Vue 3 + Quasar + jQuery + Google Fonts / Font Awesome Pro CDNs replaced by bundled React, Barlow and
  Font Awesome 6 Free, so the screen no longer needs internet access to the CDNs while the player downloads the server). Same cfx loadscreen events and progress counting,
  same image / video background switch, audio, tips, keybind pages and settings. Texts, keybinds and background are edited in `web/src/lib/content.ts`.
  `tools/ui-preview.py` now serves the resource root (like `nui://<resource>/`, so `/assets/...` resolves) and supports `scale` and `click` in `preview.json`
- UI: `uq-hud` now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, Vue 3 + Quasar + jQuery + Google Fonts / cdnfonts / Font Awesome Pro CDNs
  replaced by bundled React, Barlow and Font Awesome 6 Free). Status rings, money popups, vehicle gauges, compass and the settings menu keep their behavior and
  the Lua side, its messages and the 30 NUI callbacks are unchanged. Settings that Lua loads (`{ test = true, event, toggle }`) now sync every switch, not only the
  FPS / map shape ones, and the old `eval` is gone. Speed unit and currency live in `web/src/lib/config.ts`; the per-resolution `responsive.css` is replaced by rem sizing
- UI: `uq-radialmenu` now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, no jQuery / jQuery UI / Google Fonts CDNs, the 1.1 MB
  inline Font Awesome 5 icon table is replaced by the bundled Font Awesome 6 Free webfont). Sector layout, numbering, wheel / number-key / Backspace / Esc
  behavior and the `closeRadial` / `selectItem` callbacks are unchanged, so `config.lua` and the Lua side need no changes. Item titles are plain text now
- UI: `uq-target` now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`: the eye and the option list use the brand color, Barlow +
  Font Awesome are bundled instead of the Exo 2 / jsDelivr CDNs). The Lua side, its `response`-tagged messages and the NUI callbacks are unchanged.
  `ui/kit` got `useNuiResponse` (listen to messages tagged with `response` instead of `action`) and `debugData` accepts such messages;
  `tools/check-nui-contract.py` understands `response =` messages too
- UI: `uq-scoreboard` now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, no emoji status icons: Available / Busy / `N police`,
  rows sorted by required police, police on duty added). The Lua side and its message format are unchanged; the activity labels are
  read from every `open` message, so the panel no longer depends on the one-time `setup` message
- UI: `uq-input` now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, no jQuery, form values are controlled React state).
  The Lua side, `ShowInput` and the returned values are unchanged. Differences: `header` is shown as text (no raw HTML), a click outside
  the form no longer cancels it (Esc still does), number inputs accept decimals, custom `html/styles/*.css` files are gone (the theme replaces them)
- UI: `uq-menu` now has a React + Vite + Tailwind NUI on `ui/kit` (theme from `uq-ui`, bundled Barlow + Font Awesome instead of the jQuery /
  Google Fonts / cdnjs CDNs, item text is escaped except `<b>`, `<i>`, `<br>`). The Lua side, its message format and the menu item
  fields are unchanged; preview images added to the README
- UI: `uq-streetraces` now has a React + Vite + Tailwind NUI on `ui/kit` (start lights, racer count, prize pool; theme from `uq-ui`,
  fonts bundled instead of the Google Fonts CDN, no jQuery). The Lua side and its message format are unchanged.
  `ui/kit` got `useNuiMessage` (listen to messages that carry their fields next to `action`) and `debugData` accepts such messages.
  New `tools/check-nui-contract.py` (Lua messages/callbacks vs. UI) and `tools/ui-preview.py` (README preview images from `web/preview.json`);
  `uq-progressbar` and `uq-streetraces` have preview images in their README
- `uq-core`: character deletion also removes `phone_gallery`, `phone_tweets` and the personal `bank_statements` rows and logs a rolled back
  delete; `Player.Save` keeps the last position instead of saving `0,0,0` when the ped is gone
- Round 3 (security + missing pieces):
  - `uq-drugs`: `robCornerDrugs` / `giveStealItems` could duplicate items (unchecked `RemoveItem`, global stolen list); the client-triggered
    `updateDealerItems` (free money, stock tampering) was removed because shop purchases and stock already run server-side in `uq-inventory`
  - `uq-policejob`: evidence events now use server-side DNA / blood type / fingerprint data and only on-duty police can clear blood drops;
    added the missing `police:server:UpdateBlips` handler (2 s cooldown) and duty blips are now sent only to on-duty police/EMS instead of everyone
  - `uq-banking`: `Config.useDailyLimit` is enforced on the server (withdrawals away from a bank branch count toward `Config.dailyLimit`)
  - New resource `uq-crypto`: UQbit market used by the `uq-phone` crypto app (price, buy, sell, wallet transfer all validated on the server)
  - Fixes: phone plate lookup callback name, trunk busy event name, house purchase UI no longer waits for a missing callback,
    `uq-trucker` export guarded, `player_warns` table added to `sql/install.sql`, dead code removed (`SendEmergencyMessage`, `GetServerLogs`),
    `interact-sound` documented as an optional resource in `server.cfg.example`
- Security (round 2, server-side validation of client-controlled values):
  - `uq-banking`: amounts must be whole, finite and positive (a negative withdraw from a shared account used to *increase* it);
    job/gang accounts are limited to the boss of that exact job/gang (any boss could reach any job account); shared accounts
    check owner / users list (anyone could use any shared account by name); `renameAccount` can no longer overwrite an existing
    account (e.g. `police`); `openAccount` rejects `checking` and duplicate names before taking money; `orderCard` now charges
    `Config.cardPrice`, caps cards (`Config.maxCards`) and has a cooldown
  - `uq-phone`: `PayInvoice` reads amount/society/sender from the invoice instead of the client (it allowed paying $1 for any
    invoice, or $0) and no longer pays commission before the payer is charged; `CanTransferMoney` got the same validation as `TransferMoney`
  - `uq-core`: `AddMoney` / `RemoveMoney` / `SetMoney` reject NaN and infinity
  - `uq-policejob`: `BillPlayer` validates the amount (`Config.MaxBillAmount`), needs an on-duty officer and only credits the
    police account after the fine was collected; `JailPlayer` validates the time (`Config.MaxJailTime`); `/unjail` validates the target
  - `uq-prison`: jail time is now counted on the server (the client only displays it); prison jobs cut time through
    `prison:server:JobDone`; items are returned only after the sentence or a verified escape; the $80 starter cash is once per sentence
  - `uq-shops`: `UpdateShopItems` is server-only (a client could edit stock); `RestockShopItems` has a cooldown
  - `uq-inventory`: shop purchases require a whole amount >= 1 and a successful payment
  - `uq-weed`: harvest reads the plant type from the database and caps the seed amount
  - `uq-management`: boss/gang menus can only promote or fire members of their own job/gang
- Added shared NUI kit `ui/kit` (`@uq/kit`: design tokens, base styles, Tailwind preset, `useNuiEvent` / `fetchNui` / `useTheme`) and
  `ui/template` for new script NUIs; `uq-progressbar` now builds on the kit instead of carrying its own copy. Added docs/UI.md
- Added `uq-ui` (core UI theme: brand color, radius, font per player, `/uitheme`, broadcast to every NUI) and `uq-progressbar`
  (React + Vite + Tailwind NUI, `progressbar`-compatible `Progress` export, also `provide`s `progressbar`). The external
  `progressbar` download was removed from the txAdmin recipe and `server.cfg` files; `UQCore.Functions.Progressbar` now calls `uq-progressbar`
- Added `tools/discord-setup`: builds the English community Discord (roles, channels, forums, rules/FAQ) and wires GitHub
  releases, commits, pull requests and issues into `#releases` / `#github-feed` via webhooks
- Added release workflow: pushing a `v*` tag creates a GitHub release
- Added txAdmin deployment recipe (`txAdminRecipe/uniqcore.yaml`) and its `server.cfg`: installs UniqCore, oxmysql, ox_lib,
  menuv, PolyZone, interact-sound, progressbar, pma-voice and imports `sql/install.sql`
- Added `es_extended` bridge resource (`resources/[uq]/es_extended`): ESX server + client API on top of uq-core / uq-inventory
  (`ESX.GetPlayerFromId`, full `xPlayer`, callbacks, commands, usable items, OneSync helpers, `ESX.Game`, `ESX.Streaming`,
  `ESX.UI.Menu` registry, `esx:*` events, `@es_extended/imports.lua` and `locale.lua`); `black_money` account; optional
  read-only `users` / `owned_vehicles` views (`sql/esx_compat_views.sql`)
- `tools/uq-migrate.py`: `esx-scan`, `esx-cfg`, `esx-jobs`, `esx-items`, `esx-db` (characters, inventory, loadout, vehicles,
  identifier rewrite of other ESX tables). Tests: `tools/test-esx-bridge.py`, `tools/test-esx-migrate.py`
- Added docs/ESX.md
- Fixed: scripts listening to `QBCore:Client:OnPlayerLoaded`, `OnPlayerUnload`, `OnPlayerUpdated`, `OnSharedUpdate(Multiple)`, `PvpHasToggled`, `VehicleInfo` and `QBCore:Server:OnPlayerUpdated` were never called, because the legacy bridge did not mirror events the core also handles. These are now mirrored (core handler still runs once). Added `tools/test-compat.py`
- Fixed: `sql/install.sql` failed on a fresh database (foreign key `player_vehicles` -> `players` between different collations, then duplicate `ADD COLUMN`). `players` now has an explicit collation and every `ALTER` is guarded, so the file can be imported more than once as documented
- Fixed: stale `AUTO_INCREMENT=N` counters from old dumps in the SQL files (new servers started ids at 4144, 325, ...)
- Added `tools/uq-migrate.py`: `scan` (compatibility report, HTML/JSON), `cfg` (server.cfg rewrite), `db` (schema diff, idempotent migration script, scoped rename of old `qb-*` names), `convert`
- docs/MIGRATION.md: replaced the blanket `REPLACE(..., 'qb-', 'uq-')` advice with the migration toolkit
- Added `qbx_core` bridge resource (`resources/[uq]/qbx_core`): Qbox server/client exports, `qbx_core:*` events,
  `@qbx_core/modules/*` (lib, playerdata, utils), multi job / gang emulation through metadata (`uq_groups`)
- uq-core client: `UQCore:Player:SetPlayerData` (and the mirrored `QBCore:Player:SetPlayerData`) now fires on every
  PlayerData update, not only on the full update (needed by `QBX.PlayerData` and many QBCore scripts)
- Added docs/QBOX.md

## 0.1.0
- Forked QBCore and all available official resources; renamed to UniqCore (`uq-`, `UQCore`)
- Renamed remaining internal identifiers (`QB.*` UI namespaces, `GetQBPlayers` -> `GetUQPlayers`, etc.)
- Added QBCore compatibility: `provide 'qb-*'` on every resource, legacy event bridge, `GetQBPlayers` alias, legacy ace permission
- Added `sql/install.sql`, `tools/uq-convert.py`, English documentation
