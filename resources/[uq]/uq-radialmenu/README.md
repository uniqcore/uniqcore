# uq-radialmenu
Radial Menu Used With UQ-Core :arrows_counterclockwise:

![uq-radialmenu](preview.png)

With a custom theme (`/uitheme #ff3b4e 0.5`):

![uq-radialmenu with a custom theme](preview-theme.png)

<sub>Previews are rendered in a headless browser from the committed build on a mock background (`python3 tools/ui-preview.py uq-radialmenu`). In game the menu sits on top of the game view. The hovered sector is drawn in the brand color.</sub>

Drop-in replacement for `qb-radialmenu` (it also `provide`s `qb-radialmenu`); `config.lua`, the exports and the NUI callbacks are unchanged.

**Icons** are Font Awesome (bundled, no CDN). Use the icon's name in `config.lua` (no `fa-` or `#`, just the name like `arrow-right`).
The bundled set is Font Awesome 6 Free; the old v5 names keep working through its aliases and an unknown name is shown as a question mark.

**Controls:** mouse (hover + click), mouse wheel changes the selection, keys `1`-`9` pick an item, `Backspace` or the center goes back one level, `Esc` closes the menu.
Colors, radius and font come from `uq-ui` (`/uitheme`).

## NUI development
Shared tokens, hooks and theme come from `ui/kit` (see [docs/UI.md](../../../docs/UI.md)).
`cd web && npm i && npm run dev` (browser demo), `npm run build` writes `../html` (committed, no build step on the server).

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
