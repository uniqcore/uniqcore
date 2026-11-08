# uq-radio
Radio Script With UI

The UI is a React + Vite + Tailwind NUI on the UniqCore UI kit (`ui/kit`): colors, radius and font come from `uq-ui` (`/uitheme`).
The source is in `web/`, the build in `html/` is committed (servers do not run npm). 
## Preview
![uq-radio](preview.png)

With a custom theme (`/uitheme #ff3b4e 0.5`):

![uq-radio with a custom theme](preview-theme.png)

<sub>Previews are rendered in a headless browser from the committed build on a mock background (`python3 tools/ui-preview.py uq-radio`).</sub>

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
