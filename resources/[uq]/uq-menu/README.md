# uq-menu
Menu System for the UQCore Framework. Drop-in replacement for `qb-menu` (same exports, it also `provide`s `qb-menu`).

![uq-menu](preview.png)

With a custom theme (`/uitheme #ff3b4e 0.5`):

![uq-menu with a custom theme](preview-theme.png)

<sub>Previews are rendered in a headless browser from the committed build on a mock background (`python3 tools/ui-preview.py uq-menu`). In game the menu sits on top of the game view.</sub>

Colors, radius and font come from `uq-ui` (`/uitheme`). `icon` accepts an image URL / `nui://` path or a Font Awesome class (`fas fa-car`), both bundled (no CDN).
`image` shows a preview next to the menu while the item is hovered. `header` and `txt` accept `<b>`, `<i>` and `<br>`; any other markup is escaped.

This is a modified version of **[NH Context](https://forum.cfx.re/t/no-longer-supported-standalone-nerohiro-s-context-menu-dynamic-event-firing-menu/2564083)** by **[NeroHiro](https://github.com/nerohiro)**

## Menu Item

| Param | Description | Type | Default value |
| ----- | ----------- | ---- | ------- |
| header| The item title | string | No default |
| txt? | The item description | string | "" |
| isMenuHeader? | Whether the item is the header of the menu | boolean | false |
| disabled? | Whether the item is clickable | boolean | false |
| params | The options of the menu | table | No default |
| params.event | Event name, command or function | string \| function | "" |
| params.isAction? | Whether the event is a function | boolean | false |
| params.isServer? | Whether the event is the name of a server event | boolean | false |
| params.isCommand? | Whether the event is the name of command | boolean | false |
| params.isUQCommand? | Whether the event is the name of a uqcore command | boolean | false |
| params.args? | Arguments for the events/commans/function | table | nil |


# Examples

```LUA
RegisterCommand("uqmenutest", function(source, args, raw)
    exports["uq-menu"]:openMenu({
        {
            header = "Main Title",
            isMenuHeader = true, -- Set to true to make a nonclickable title
        },
        {
            header = "Sub Menu Button",
            txt = "This goes to a sub menu",
            params = {
                event = "uq-menu:client:testMenu2",
                args = {
                    number = 1,
                }
            }
        },
        {
            header = "Sub Menu Button",
            txt = "This goes to a sub menu",
            disabled = true,
            -- hidden = true, -- doesnt create this at all if set to true
            params = {
                event = "uq-menu:client:testMenu2",
                args = {
                    number = 1,
                }
            }
        },
    })
end)
```
```LUA
RegisterNetEvent('uq-menu:client:testMenu2', function(data)
    local number = data.number
    exports["uq-menu"]:openMenu({
        {
            header = "< Go Back",
        },
        {
            header = "Number: "..number,
            txt = "Other",
            params = {
                event = "uq-menu:client:testButton",
                args = {
                    message = "This was called by clicking this button"
                }
            }
        },
    })
end)
```
```LUA
RegisterNetEvent('uq-menu:client:testButton', function(data)
    TriggerEvent('UQCore:Notify', data.message)
end)
```

# License

    QBCore Framework
    Copyright (C) 2021 Joshua Eger

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>

## NUI development
Shared tokens, hooks and theme come from `ui/kit` (see [docs/UI.md](../../../docs/UI.md)).
`cd web && npm i && npm run dev` (browser demo), `npm run build` writes `../html` (committed, no build step on the server).
