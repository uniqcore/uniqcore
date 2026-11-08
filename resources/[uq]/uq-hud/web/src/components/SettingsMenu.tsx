import { useEffect, useRef, useState } from 'react'
import { fetchNui, useEscClose, useNuiMessage } from '@uq/kit'
import { useSettings } from '../lib/settings'

interface Item { key: string; label: string; caption?: string; options?: [string, string] }
interface Section { title: string; items: Item[] }

const SECTIONS: Section[] = [
  { title: 'Options', items: [
    { key: 'isOutMapChecked', label: 'Show minimap only in vehicle', caption: 'Disabling this keeps your minimap on screen at all times' },
    { key: 'isOutCompassChecked', label: 'Show compass only in vehicle', caption: 'Disabling this keeps your compass on screen at all times' },
    { key: 'isCompassFollowChecked', label: 'Compass follows camera', caption: 'Disabling this stops the mouse from rotating the compass' },
  ] },
  { title: 'Notifications', items: [
    { key: 'isOpenMenuSoundsChecked', label: 'Menu sound effects' },
    { key: 'isResetSoundsChecked', label: 'Reset HUD sound effects' },
    { key: 'isListSoundsChecked', label: 'GUI sound effects' },
    { key: 'isMapNotifChecked', label: 'Map notifications' },
    { key: 'isLowFuelChecked', label: 'Low fuel alert' },
    { key: 'isCinematicNotifChecked', label: 'Cinematic mode notifications' },
  ] },
  { title: 'Status', items: [
    { key: 'isDynamicHealthChecked', label: 'Show health always' },
    { key: 'isDynamicArmorChecked', label: 'Show armor always' },
    { key: 'isDynamicHungerChecked', label: 'Show hunger always' },
    { key: 'isDynamicThirstChecked', label: 'Show thirst always' },
    { key: 'isDynamicStressChecked', label: 'Show stress always' },
    { key: 'isDynamicOxygenChecked', label: 'Show oxygen always' },
  ] },
  { title: 'Vehicle', items: [
    { key: 'isChangeFPSChecked', label: 'Speedometer refresh', options: ['Optimized', 'Synced'],
      caption: 'Synced keeps the speedometer in real time but is more demanding on your machine' },
    { key: 'isToggleMapShapeChecked', label: 'Minimap shape', options: ['circle', 'square'],
      caption: 'Choose a round or a square minimap' },
    { key: 'isHideMapChecked', label: 'Minimap enabled' },
    { key: 'isToggleMapBordersChecked', label: 'Minimap borders' },
    { key: 'isDynamicEngineChecked', label: 'Show engine always' },
    { key: 'isDynamicNitroChecked', label: 'Show nitro always' },
  ] },
  { title: 'Compass', items: [
    { key: 'isChangeCompassFPSChecked', label: 'Compass refresh', options: ['Optimized', 'Synced'],
      caption: 'Synced keeps the compass in real time but is more demanding on your machine' },
    { key: 'isShowCompassChecked', label: 'Compass enabled', caption: 'Disabling this hides the compass strip' },
    { key: 'isShowStreetsChecked', label: 'Street names', caption: 'Show the street and crossing names' },
    { key: 'isPointerShowChecked', label: 'Compass pointer', caption: 'Marker that pinpoints your exact direction' },
    { key: 'isDegreesShowChecked', label: 'Compass degrees', caption: 'Show your heading in degrees' },
  ] },
  { title: 'Cinematic mode', items: [
    { key: 'isCinematicModeChecked', label: 'Enabled' },
  ] },
]

function Switch({ on, onClick, label }: { on: boolean; onClick: () => void; label: string }) {
  return (
    <button type="button" role="switch" aria-checked={on} aria-label={label} onClick={onClick}
      className={`relative h-[1.3rem] w-[2.4rem] shrink-0 rounded-full border transition-colors ${on ? 'border-brand bg-brand' : 'border-g4 bg-g5'}`}>
      <span className={`absolute left-[0.15rem] top-[0.15rem] h-[0.85rem] w-[0.85rem] rounded-full transition-transform duration-150 ${on ? 'translate-x-[1.1rem] bg-ink' : 'bg-g3'}`} />
    </button>
  )
}

function Segment({ value, options, onClick }: { value: string; options: [string, string]; onClick: () => void }) {
  return (
    <div className="flex shrink-0 overflow-hidden rounded-uq border border-g4">
      {options.map(o => (
        <button key={o} type="button" onClick={() => value !== o && onClick()}
          className={`display px-[0.8rem] py-[0.35rem] text-[0.8rem] tracking-[0.08em] transition-colors ${value === o ? 'bg-brand text-on' : 'bg-g6 text-g3 hover:text-g1'}`}>
          {o}
        </button>
      ))}
    </div>
  )
}

function ResetButton({ label, busyLabel, onClick }: { label: string; busyLabel: string; onClick: () => void }) {
  const [busy, setBusy] = useState(false)
  const timer = useRef<number>()
  useEffect(() => () => window.clearTimeout(timer.current), [])
  return (
    <button type="button" disabled={busy}
      onClick={() => { setBusy(true); onClick(); timer.current = window.setTimeout(() => setBusy(false), 3000) }}
      className="display h-[2.3rem] w-[9.5rem] rounded-uq bg-brand text-[1rem] tracking-[0.06em] text-on transition-opacity hover:bg-brand2 disabled:opacity-50">
      {busy ? busyLabel : label}
    </button>
  )
}

export function SettingsMenu() {
  const { values, toggle } = useSettings()
  const [open, setOpen] = useState(false)

  const close = () => { setOpen(false); fetchNui('closeMenu') }
  useNuiMessage('open', () => setOpen(true))
  useEscClose(close, open)

  if (!open) return null
  return (
    <div id="hud-menu" className="fixed left-1/2 top-[45%] flex max-h-[36rem] w-[40rem] -translate-x-1/2 -translate-y-1/2 animate-[uq-rise_0.18s_ease-out] flex-col rounded-uq border border-g5 bg-g7/95">
      <div className="flex items-center justify-between border-b border-g5 px-[1.4rem] py-[1rem]">
        <div className="display text-[1.6rem]">HUD <span className="text-brand">Settings</span></div>
        <button type="button" onClick={close} aria-label="Close"
          className="flex h-[2rem] w-[2rem] items-center justify-center rounded-uq border border-g4 text-g2 hover:border-brand hover:text-brand">
          <i className="fa-solid fa-xmark" />
        </button>
      </div>

      <div className="noscroll flex-1 overflow-y-auto px-[1.4rem] pb-[1.2rem]">
        <div className="lbl mt-[1.1rem]">Reset HUD</div>
        <div className="mt-[0.6rem] flex items-center gap-[1rem]">
          <ResetButton label="Reset settings" busyLabel="Resetting..." onClick={() => fetchNui('resetStorage')} />
          <p className="text-[0.8rem] text-g3">Restores every setting to its default.</p>
        </div>
        <div className="mt-[0.6rem] flex items-center gap-[1rem]">
          <ResetButton label="Reset HUD" busyLabel="Resetting..." onClick={() => fetchNui('restartHud')} />
          <p className="text-[0.8rem] text-g3">HUD acting up? Give it a restart. You can also use /resethud.</p>
        </div>

        {SECTIONS.map(sec => (
          <div key={sec.title}>
            <div className="lbl mt-[1.4rem] border-t border-g5 pt-[1rem]">{sec.title}</div>
            {sec.items.map(it => (
              <div key={it.key} className="flex items-center justify-between gap-[1rem] py-[0.5rem]">
                <div className="min-w-0">
                  <div className="text-[0.95rem] text-g1">{it.label}</div>
                  {it.caption && <div className="text-[0.75rem] leading-snug text-g3">{it.caption}</div>}
                </div>
                {it.options
                  ? <Segment value={String(values[it.key])} options={it.options} onClick={() => toggle(it.key)} />
                  : <Switch on={values[it.key] === true} label={it.label} onClick={() => toggle(it.key)} />}
              </div>
            ))}
          </div>
        ))}
      </div>
    </div>
  )
}
