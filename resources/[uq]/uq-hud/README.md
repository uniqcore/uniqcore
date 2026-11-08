# uq-hud

Player and vehicle HUD for UniqCore: status rings (health, armor, hunger, thirst, stress, oxygen, voice, armed, engine, nitro, harness, cruise, parachute),
cash / bank popups, speedometer with fuel, altitude and seatbelt gauges, a street-name compass and an in-game settings menu.
Drop-in replacement for `qb-hud` (it `provide`s `qb-hud`); the Lua side, its NUI messages and callbacks are unchanged.

![uq-hud](preview.png)

Settings menu (`/menu`, default key `I`), default and with a custom theme (`/uitheme #ff3b4e 0.5`):

![uq-hud settings](preview-menu.png)
![uq-hud settings with a custom theme](preview-theme.png)

<sub>Previews are rendered in a headless browser from the committed build on a mock background (`python3 tools/ui-preview.py uq-hud`). In game the HUD sits on top of the game view, the circle is the frame drawn around the minimap.</sub>

The compass marker, the settings menu and the money popups follow the `uq-ui` theme (`/uitheme`). The status colors stay fixed on purpose (red = low, green = health ...).
Font Awesome and the fonts are bundled, nothing is loaded from a CDN.

## Build options
`web/src/lib/config.ts` holds what the Lua side does not send: `SPEED_UNIT` (keep it in sync with `Config.UseMPH` in `config.lua`) and the currency used by the cash / bank popups. Run `npm run build` after changing them.

## NUI development
Shared tokens, hooks and theme come from `ui/kit` (see [docs/UI.md](../../../docs/UI.md)).
`cd web && npm i && npm run dev` (browser demo), `npm run build` writes `../html` (committed, no build step on the server).

# Things you should know:
* To open the menu in-game the **default key** is **"I"** or you can type **"/menu"**
* Your settings will **always** be **stored locally**, so even if you delete the resource it **will** keep your current settings. The **only** way you can wipe the local storage sucessfully is by clicking the **"Reset Settings"** button on the in-game menu
* If you want the new super snazzy sound effects for the menu, you'll need to download the latest update of [interact-sound](https://github.com/qbcore-framework/interact-sound) <br>
(comes with new open menu sound, close menu sound, click menu sound)
* If you receive ```attempt to index a nil value (global 'Lang')``` in your F8 console, the fastest way you can fix that issue is by downloading a new version via txAdminRecipe but if you are unable to do that because of the progress you’ve made on your existing build; you’ll have to unfortunately go through and download each one from the GitHub which I do not recommend. Save yourself a lot of time and pain by just downloading the recipe!

# FAQ
##
**Q:** Why do my borders not align with the maps?

**A:** Most of the time it generally means your safezone is not set to default in your GTA settings. (Settings/Display/"Restore Defaults")
##

##
**Q:** How do I enable dev mode?

**A:** Simple! All you have to do is type /admin and navigate through the menu to the last section called "Developer Options" and inside there you should see "Dev Mode", this will keep you invincible and add a cool developer icon in your circles/radials 
##

##
**Q:** What does the purple circle/radial do?

**A:** That is your harness indicator! When you have the item "harness" in your inventory and while in a vehicle it will appear. Also, when you use your item "harness", the circle/radial will reflect the amount of uses left and decrease overtime.
##
