# uq-streetraces

Street racing for UniqCore: quick vehicle races between players with a cash stake. The winner takes the prize pool.

![Start lights and race info](preview.png)

On "GO" all lights turn green (shown here with a custom theme, `/uitheme #ff3b4e 0.5`):

![GO](preview-go.png)

<sub>Previews are rendered in a headless browser from the committed build on a mock background (`python3 tools/ui-preview.py uq-streetraces`). In game the panel sits at the top of the screen.</sub>

## Commands

Names can be changed in `config.lua` (`Config.Commands`).

| Command | What it does |
| --- | --- |
| `/createrace [amount]` | Create a race with a stake. Set a waypoint first: it is the finish line and must be at least `Config.MinimumRaceDistance` away |
| `/startrace` | Start the countdown of the race you created |
| `/cancelrace` | Cancel the race you created (stakes are paid back) |
| `/quitrace` | Leave a race you joined |

The stake must be between `Config.MinimumStake` and `Config.MaximumStake`.

## Theme

Colors, radius and font come from `uq-ui` (`/uitheme`). The red and green of the start lights stay fixed on purpose, so the
signal is readable with any brand color.

## NUI development

Shared tokens, hooks and theme come from `ui/kit` (see [docs/UI.md](../../../docs/UI.md)).
`cd web && npm i && npm run dev` (browser demo), `npm run build` writes `../html` (committed, no build step on the server).
`python3 tools/check-nui-contract.py uq-streetraces` checks that the UI handles every NUI message the Lua code sends.

The Lua side sends the fields next to `action` (`racers`, `currency`, `prizepool`, `payload`), the UI reads them with `useNuiMessage`.

| Message | Fields | Effect |
| --- | --- | --- |
| `SHOW_UI` | | Show the panel, lights off |
| `HIDE_UI` | | Fade the panel out |
| `COUNTDOWN` | `payload` = `5`..`1` or `'GO'` | Light `6 - payload` turns red (and stays), `'GO'` turns all lights green |
| `RESET` | | Lights off |
| `UPDATE_RACE_INFO` | `racers`, `currency`, `prizepool` | Update the racer count and the prize pool |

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
