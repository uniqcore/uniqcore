/**
 * Everything a server owner edits: texts, keybinds and the background.
 * Run `npm run build` (in ../) after changing it. Asset paths are relative to the resource root
 * (the loadscreen runs at nui://uq-loading/, so '/assets/...' points into ../assets).
 */
export const SERVER_NAME = 'UQCore Server'
export const LOGO = '/assets/branding/uqcore.svg'
export const MUSIC = '/assets/audio/noncopyright.mp3'
export const MUSIC_VOLUME = 0.05

/** 'image' shows BACKGROUND_IMAGE, 'video' shows BACKGROUND_VIDEO (muted, looping) */
export const BACKGROUND: 'image' | 'video' = 'image'
export const BACKGROUND_IMAGE = '/assets/images/1.png'
export const BACKGROUND_VIDEO = '/assets/video/freestockvideo.mp4'

export const TIP_INTERVAL_MS = 7000

export const TIPS = [
  { text: 'You can add/remove items, vehicles, jobs & gangs through the shared folder.', credit: 'Photo captured by: Markyoo#8068' },
  { text: 'Adding additional player data can be achieved by modifying the uq-core player.lua file.', credit: 'Photo captured by: ihyajb#9723' },
  { text: 'All server-specific adjustments can be made in the config.lua files throughout the build.', credit: 'Photo captured by: FLAPZ[INACTIV]#9925' },
  { text: 'For additional support please join our community Discord', credit: 'Photo captured by: Robinerino#1312' },
]

export const DOWNLOAD = {
  title: `Downloading ${SERVER_NAME}`,
  text: "Hold tight while we begin downloading all the resources/assets required to play on this server.\n\nAfter the download has finished successfully you'll be placed into the server and this screen will disappear. Please don't leave or turn off your PC.",
}

export const SETTINGS = {
  title: 'Settings',
  audio: 'When disabled the current audio track is stopped.',
  autoplay: 'When disabled the tips stop cycling and stay on the one shown.',
  video: 'When disabled the background video is paused.',
}

export const KEYBINDS_TITLE = 'Default keybinds'
/** icon = file name in assets/keybinds (without .svg), wide = key cap that is wider than a square one */
export const KEYBIND_PAGES: { icon: string; label: string; wide?: boolean }[][] = [
  [
    { icon: 'TAB', label: 'Open Inventory', wide: true },
    { icon: 'Tilde', label: 'Cycle Proximity' },
    { icon: 'M', label: 'Open Phone' },
    { icon: 'B', label: 'Toggle Seat Belt' },
    { icon: 'LALT', label: 'Open Target Menu', wide: true },
    { icon: 'F1', label: 'Radial Menu' },
    { icon: 'I', label: 'Open HUD Menu' },
    { icon: 'LALT', label: 'Talk Over Radio', wide: true },
  ],
  [
    { icon: 'L', label: 'Vehicle Locks' },
    { icon: 'G', label: 'Toggle Engine' },
    { icon: 'B', label: 'Pointer Emote' },
    { icon: 'HOME', label: 'Open Scoreboard', wide: true },
    { icon: 'Z', label: 'Keybind Slots' },
    { icon: 'X', label: 'Hands Up Emote' },
    { icon: 'NUM', label: 'Use Item Slots', wide: true },
    { icon: 'Y', label: 'Cruise Control' },
  ],
]
