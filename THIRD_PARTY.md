# Third-party assets and libraries

UniqCore code is GPL-3.0 (see [LICENSE](LICENSE) and [NOTICE.md](NOTICE.md)). Everything below was **not written
by the UniqCore authors**. The GPL does not automatically cover these files, so each one keeps its own terms.

Status meaning:

- **Verified**: the license is stated in the file itself or is well known for that library.
- **Check before public release**: the origin or redistribution terms could not be confirmed from the repository.
  Confirm them, replace the file, or move it out of the repo before the repo goes public.

## Libraries

| Where | What | License | Status |
|---|---|---|---|
| `uq-vehiclesales/html/vue.min.js` | Vue.js v2.6.14 | MIT (Evan You) | Verified (header) |
| `uq-policejob/html/vue.min.js` | Vue.js v2.5.13 | MIT (Evan You) | Verified (header) |
| `uq-multicharacter/html/vue.js` | Vue.js v2.7.14 | MIT (Evan You) | Verified (header) |
| `uq-spawn/html/vue.js` | Vue.js v2.7.8 | MIT (Evan You) | Verified (header) |
| `uq-progressbar/html/*.woff*` | Barlow / Barlow Condensed fonts | SIL Open Font License 1.1 | Verified; keep the OFL text with the fonts |
| `uq-radialmenu/html/js/RadialMenu.js` | Radial menu implementation | no header in the file | Check before public release |
| `uq-menu` | Modified version of NH Context by NeroHiro (named in its README) | original terms not in the repo | Check before public release |
| `uq-policejob/html/vcr-ocd.ttf` | VCR-style font | not stated | Check before public release |

## Game-derived and map assets

| Where | What | Status |
|---|---|---|
| `uq-interior/stream/*`, `uq-interior/k4mb1shellstarter.pdf` (about 58 MB) | K4MB1 starter shells (credited in its README). The GPL file in that folder only covers the Lua scripts | Check before public release: confirm K4MB1 allows redistribution, or ship the scripts only and link to the shells |
| `uq-radialmenu/stream/prop_ld_binbag_01.*` | Replacement of a GTA V prop model | Check before public release: derived from Rockstar assets |
| `uq-hud/stream/minimap.ytd`, `squaremap.ytd`, `circlemap.ytd`, `minimap.gfx` | Custom minimap textures and Scaleform file | Check before public release: author not stated |
| `uq-mechanicjob/stream/vehicle_paint_ramps.ytd` | Texture dictionary | Check before public release: author not stated |
| `uq-smallresources/stream/car_gen_disablers/*.ymap` | Map files that disable parked car spawns | Edits of GTA V map data; common in FiveM, low risk |

## Media

| Where | What | Status |
|---|---|---|
| `uq-loading/assets/audio/noncopyright.mp3` (3.2 MB) | Loading screen music | Check before public release: no author or license recorded |
| `uq-loading/assets/video/freestockvideo.mp4` (1.8 MB) | Stock background video | Check before public release: stock site license may forbid redistribution |
| `uq-loading/assets/images/*` | Loading screen images | Check before public release |
| `uq-doorlock/html/sounds/*.ogg`, `uq-minigames/html/sounds/*.ogg` | Sound effects | Check before public release: source not recorded |
| `uq-phone/html/img/apps/whatsapp-chat*.png`, `bank-logo.png` | App icons | WhatsApp is a trademark; replace with original artwork |
| `uq-phone/html/img/backgrounds/*`, `uq-radio/html/img/*`, `uq-hotdogjob/html/icon.png`, `uq-policejob/html/fingerprint.png` | Images | Check before public release: source not recorded |

## How to clear an item

Record the author, the license and a link here, and keep the license text next to the file. If the terms do not
allow redistribution, replace the file with something you made or that is CC0/MIT, or remove it and document where to get it.
