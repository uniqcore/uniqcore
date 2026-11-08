# uq-multicharacter
Multi Character Feature for UQ-Core Framework :people_holding_hands:

Added support for setting default number of characters per player per Rockstar license

![uq-multicharacter](preview.png)

Character registration with a custom theme (`/uitheme #ff3b4e 0.5`):

![uq-multicharacter registration](preview-register.png)

<sub>Previews are rendered in a headless browser from the committed build on a mock background (`python3 tools/ui-preview.py uq-multicharacter`). In game the panels sit next to the character ped.</sub>

Colors, radius and font come from `uq-ui` (`/uitheme`). The UI source is in `web/` (React + Vite + Tailwind on `ui/kit`), the build in `html/` is committed.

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
- [uq-spawn](https://github.com/uniqcore/uniqcore/tree/main/resources/%5Buq%5D/uq-spawn) - Spawn selector
- [uq-apartments](https://github.com/uniqcore/uniqcore/tree/main/resources/%5Buq%5D/uq-apartments) - For giving the player a apartment after creating a character.
- [uq-clothing](https://github.com/uniqcore/uniqcore/tree/main/resources/%5Buq%5D/uq-clothing) - For the character creation and saving outfits.
- [uq-weathersync](https://github.com/uniqcore/uniqcore/tree/main/resources/%5Buq%5D/uq-weathersync) - For adjusting the weather while player is creating a character.

## Screenshots
![Character Selection](https://cdn.discordapp.com/attachments/934470871333105674/1014215694394589294/unknown.png)
![Character Registration](https://cdn.discordapp.com/attachments/934470871333105674/1014215687700488304/unknown.png)

## Features
- Ability to create up to 5 characters and delete any character.
- Ability to see character information during selection.

## Installation
### Manual
- Download the script and put it in the `[uq]` directory.
- Add the following code to your server.cfg/resouces.cfg
```
ensure uq-core
ensure uq-multicharacter
ensure uq-spawn
ensure uq-apartments
ensure uq-clothing
ensure uq-weathersync
```
