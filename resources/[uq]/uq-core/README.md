# uq-core

### [Official UQCore Documentation](https://github.com/uniqcore/uniqcore/tree/main/docs)

## Notifications and draw text

![uq-core notifications](preview.png)

With a custom theme (`/uitheme #ff3b4e 0.5`):

![uq-core notifications with a custom theme](preview-theme.png)

![uq-core draw text](preview-drawtext.png)

<sub>Previews are rendered in a headless browser from the committed build on a mock background (`python3 tools/ui-preview.py uq-core`).</sub>

Colors, radius and font come from `uq-ui` (`/uitheme`). The UI source is in `web/` (React + Vite + Tailwind on `ui/kit`), the build in `html/` is committed.
Notification position, progress bar and variants (`classes`, `icon` as a Material Icons name or a Font Awesome solid class) still come from `UQCore.Config.Notify`.

# License

    QBCore Framework
    Copyright (C) 2015-2022 ESX (Jérémie N'gadi), Joshua Eger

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
