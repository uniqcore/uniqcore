# uq-scoreboard
Scoreboard for UQ-Core. Drop-in replacement for `qb-scoreboard` (it also `provide`s `qb-scoreboard`).

![uq-scoreboard](preview.png)

With a custom theme (`/uitheme #ff3b4e 0.5`):

![uq-scoreboard with a custom theme](preview-theme.png)

<sub>Previews are rendered in a headless browser from the committed build on a mock background (`python3 tools/ui-preview.py uq-scoreboard`). In game the panel sits on top of the game view.</sub>

Shows, for every entry of `Config.IllegalActions`, whether it is available, busy or how many police are still needed, plus the police on duty and the player count.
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
