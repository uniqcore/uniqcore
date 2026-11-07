# uq-progressbar

Progress bar for UniqCore. Drop-in replacement for `progressbar` (same `Progress` export, so
`UQCore.Functions.Progressbar` and legacy scripts keep working). It also `provide`s `progressbar`.

![uq-progressbar](preview.png)

With a custom theme (`/uitheme #ff3b4e 0.5`):

![uq-progressbar with a custom theme](preview-theme.png)

<sub>Previews are rendered in a headless browser from the committed build on a mock background (`python3 tools/ui-preview.py uq-progressbar`). In game the bar sits on top of the game view.</sub>

```lua
exports['uq-progressbar']:Progress({
    name = 'repair',
    label = 'Repairing vehicle',
    duration = 8000,
    useWhileDead = false,
    canCancel = true,
    controlDisables = { disableMovement = true, disableCarMovement = true, disableMouse = false, disableCombat = true },
    animation = { animDict = 'mini@repair', anim = 'fixing_a_ped', flags = 49 },
    prop = { model = 'prop_tool_wrench', bone = 60309, coords = { x = 0.0, y = 0.0, z = 0.0 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
}, function(cancelled)
    if cancelled then return end
    -- finished
end)
```

Other exports: `Cancel()`, `IsActive()`, `isDoingSomething()`.
Blocking helper: add `client_script '@uq-progressbar/import.lua'`, then `if UQProgress({ ... }) then ... end`.

Colors, radius and font come from `uq-ui` (`/uitheme`). Set `Config.Debug = true` for the `/uqprogress [ms]` test command.

## NUI development
Shared tokens, hooks and theme come from `ui/kit` (see [docs/UI.md](../../../docs/UI.md)).
`cd web && npm i && npm run dev` (browser demo), `npm run build` writes `../html` (committed, no build step on the server).
