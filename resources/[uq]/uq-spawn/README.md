# uq-spawn
Spawn Selector for UQ-Core Framework :eagle:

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


## Dependencies
- [uq-core](https://github.com/uniqcore/uniqcore/tree/main/resources/%5Buq%5D/uq-core)
- [uq-houses](https://github.com/uniqcore/uniqcore/tree/main/resources/%5Buq%5D/uq-houses) - Lets player select the house
- [uq-apartment](https://github.com/qbcore-framework/qb-apartment) - Lets player select the apartment
- [uq-garages](https://github.com/uniqcore/uniqcore/tree/main/resources/%5Buq%5D/uq-garages) - For house garages

## Screenshots
![uq-spawn](preview.png)

New character (apartment choice) with a custom theme (`/uitheme #ff3b4e 0.5`):

![uq-spawn with a custom theme](preview-theme.png)

<sub>Previews are rendered in a headless browser from the committed build on a mock background (`python3 tools/ui-preview.py uq-spawn`). In game the panel sits on top of the spawn camera.</sub>

Colors, radius and font come from `uq-ui` (`/uitheme`). The UI source is in `web/` (React + Vite + Tailwind on `ui/kit`), the build in `html/` is committed.

## Features
- Ability to select spawn after selecting the character

## Installation
### Manual
- Download the script and put it in the `[uq]` directory.
- Add the following code to your server.cfg/resouces.cfg
```
ensure uq-core
ensure uq-spawn
ensure uq-apartments
ensure uq-garages
```

## Configuration
An example to add spawn option
```
UQ.Spawns = {
    ["spawn1"] = { -- Needs to be unique
        coords = vector4(1.1, -1.1, 1.1, 180.0), -- Coords player will be spawned
        location = "spawn1", -- Needs to be unique
        label = "Spawn 1 Name", -- This is the label which will show up in selection menu.
    },
    ["spawn2"] = { -- Needs to be unique
        coords = vector4(1.1, -1.1, 1.1, 180.0), -- Coords player will be spawned
        location = "spawn2", -- Needs to be unique
        label = "Spawn 2 Name", -- This is the label which will show up in selection menu.
    },
}
```
