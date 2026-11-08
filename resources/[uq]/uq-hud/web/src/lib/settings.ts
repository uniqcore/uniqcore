import { useCallback, useEffect, useState } from 'react'
import { fetchNui } from '@uq/kit'

type Value = boolean | string

export interface SettingDef {
  key: string
  /** name of the RegisterNUICallback in client.lua (called without payload, Lua flips its own state) */
  cb: string
  def: Value
}

const bool = (key: string, cb: string, def: boolean): SettingDef => ({ key, cb, def })

export const SETTINGS: SettingDef[] = [
  bool('isOutMapChecked', 'showOutMap', true),
  bool('isOutCompassChecked', 'showOutCompass', true),
  bool('isCompassFollowChecked', 'showFollowCompass', true),
  bool('isOpenMenuSoundsChecked', 'openMenuSounds', true),
  bool('isResetSoundsChecked', 'resetHudSounds', true),
  bool('isListSoundsChecked', 'checklistSounds', true),
  bool('isMapNotifChecked', 'showMapNotif', true),
  bool('isLowFuelChecked', 'showFuelAlert', true),
  bool('isCinematicNotifChecked', 'showCinematicNotif', true),
  bool('isDynamicHealthChecked', 'dynamicHealth', false),
  bool('isDynamicArmorChecked', 'dynamicArmor', false),
  bool('isDynamicHungerChecked', 'dynamicHunger', false),
  bool('isDynamicThirstChecked', 'dynamicThirst', false),
  bool('isDynamicStressChecked', 'dynamicStress', false),
  bool('isDynamicOxygenChecked', 'dynamicOxygen', false),
  { key: 'isChangeFPSChecked', cb: 'changeFPS', def: 'Optimized' },
  { key: 'isToggleMapShapeChecked', cb: 'ToggleMapShape', def: 'circle' },
  bool('isHideMapChecked', 'HideMap', true),
  bool('isToggleMapBordersChecked', 'ToggleMapBorders', true),
  bool('isDynamicEngineChecked', 'dynamicEngine', false),
  bool('isDynamicNitroChecked', 'dynamicNitro', false),
  { key: 'isChangeCompassFPSChecked', cb: 'changeCompassFPS', def: 'Optimized' },
  bool('isShowCompassChecked', 'showCompassBase', true),
  bool('isShowStreetsChecked', 'showStreetsNames', true),
  bool('isPointerShowChecked', 'showPointerIndex', true),
  bool('isDegreesShowChecked', 'showDegreesNum', true),
  bool('isCinematicModeChecked', 'cinematicMode', false),
]

const BY_KEY = Object.fromEntries(SETTINGS.map(s => [s.key, s]))
/** Lua stores the compass switch under a different name than the old NUI used */
const ALIAS: Record<string, string> = { isCompassShowChecked: 'isShowCompassChecked' }
const STORAGE_PREFIX = 'uq-hud:'

const read = (s: SettingDef): Value => {
  try {
    const raw = localStorage.getItem(STORAGE_PREFIX + s.key)
    if (raw === null) return s.def
    return typeof s.def === 'boolean' ? raw === 'true' : raw
  } catch { return s.def }
}
const write = (key: string, v: Value) => {
  try { localStorage.setItem(STORAGE_PREFIX + key, String(v)) } catch { /* storage can be unavailable */ }
}

/** Normalise what Lua sends (booleans for the FPS switches, any case for the map shape) */
function normalise(s: SettingDef, v: unknown): Value {
  if (s.key === 'isToggleMapShapeChecked') return String(v).toLowerCase() === 'square' ? 'square' : 'circle'
  if (s.key === 'isChangeFPSChecked' || s.key === 'isChangeCompassFPSChecked') {
    if (typeof v === 'boolean') return v ? 'Optimized' : 'Synced'
    return v === 'Synced' ? 'Synced' : 'Optimized'
  }
  return v === true || v === 'true'
}

export function useSettings() {
  const [values, setValues] = useState<Record<string, Value>>(() =>
    Object.fromEntries(SETTINGS.map(s => [s.key, read(s)])))

  // Lua pushes its saved settings with { test = true, event = key, toggle = value } (no `action`)
  useEffect(() => {
    const onMessage = (e: MessageEvent) => {
      const m = e.data
      if (!m || m.test !== true || typeof m.event !== 'string') return
      const s = BY_KEY[ALIAS[m.event] ?? m.event]
      if (!s) return
      const v = normalise(s, m.toggle)
      write(s.key, v)
      setValues(prev => (prev[s.key] === v ? prev : { ...prev, [s.key]: v }))
    }
    window.addEventListener('message', onMessage)
    return () => window.removeEventListener('message', onMessage)
  }, [])

  /** Flip a setting: tell Lua (it flips its own copy) and mirror the result here */
  const toggle = useCallback((key: string) => {
    const s = BY_KEY[key]
    setValues(prev => {
      const cur = prev[key]
      const next: Value =
        typeof s.def === 'boolean' ? !cur
        : key === 'isToggleMapShapeChecked' ? (cur === 'circle' ? 'square' : 'circle')
        : (cur === 'Optimized' ? 'Synced' : 'Optimized')
      write(key, next)
      return { ...prev, [key]: next }
    })
    fetchNui(s.cb)
  }, [])

  return { values, toggle }
}
