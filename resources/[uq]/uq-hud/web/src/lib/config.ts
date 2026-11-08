/**
 * Display options that are baked into the build (the Lua side only sends the raw number).
 * Keep SPEED_UNIT in sync with Config.UseMPH in ../config.lua, then run `npm run build`.
 */
export const SPEED_UNIT: 'MPH' | 'KPH' = 'MPH'
export const SPEED_MAX = SPEED_UNIT === 'MPH' ? 200 : 320
export const CURRENCY = 'USD'
