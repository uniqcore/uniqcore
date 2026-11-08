import { useCallback, useState } from 'react'
import { debugData, fetchNui, useEscClose, useNuiMessage, useTheme } from '@uq/kit'
import { FIELDS, Field } from './fields'

/*
 * Lua contract (client/tunerchip.lua) - unchanged, fields are sent next to `action`:
 *   openTuner { stats = { [handlingName] = number } }      NUI focus is given by Lua
 * NUI callbacks: saveTune { [handlingName] = number }, reset, closeTuner.
 * Reset closes the tuner (Lua re-opens it with the original values), like before.
 */

debugData([
  {
    action: 'openTuner', delay: 400,
    stats: {
      fMass: 1600, fInitialDragCoeff: 10.5, fDownforceModifier: 8, nInitialDriveGears: 6, fInitialDriveForce: 0.32,
      fDriveInertia: 1, fDriveBiasFront: 0.4, fInitialDriveMaxFlatVel: 180, fClutchChangeRateScaleUpShift: 2.4,
      fClutchChangeRateScaleDownShift: 2.4,
    },
  },
])

const TABS = Object.keys(FIELDS)
const title = (s: string) => s.charAt(0).toUpperCase() + s.slice(1)

// a value is valid when it is empty (not sent) or a number inside the field range
function invalid(field: Field, raw: string | undefined) {
  if (raw === undefined || raw.trim() === '') return false
  const v = parseFloat(raw)
  return Number.isNaN(v) || v < field.min || v > field.max
}

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  const [stats, setStats] = useState<Record<string, number> | null>(null)
  const [tab, setTab] = useState(TABS[0])
  const [edits, setEdits] = useState<Record<string, string>>({})
  const [hint, setHint] = useState('')

  useNuiMessage('openTuner', (m: any) => {
    setStats(m.stats ?? {})
    setEdits({})
    setTab(TABS[0])
    setHint('')
  })

  const close = useCallback(() => { setStats(null); fetchNui('closeTuner') }, [])
  useEscClose(close, !!stats)

  if (!stats) return null

  const all = Object.values(FIELDS).flat()
  const hasError = all.some(f => invalid(f, edits[f.id]))
  const tabHasError = (t: string) => FIELDS[t].some(f => invalid(f, edits[f.id]))

  const save = () => {
    if (hasError) return
    const data: Record<string, number> = {}
    for (const f of all) {
      const raw = edits[f.id]
      if (raw !== undefined && raw.trim() !== '') data[f.id] = parseFloat(raw)
    }
    fetchNui('saveTune', data)
  }
  const reset = () => { fetchNui('reset'); close() }

  return (
    <div className="pointer-events-none fixed inset-0 flex items-center justify-center">
      <div className="pointer-events-auto flex h-[44rem] max-h-[92vh] w-[52rem] max-w-[96vw] flex-col overflow-hidden rounded-uq border border-g5 bg-g7/95" style={{ animation: 'uq-rise .2s ease-out both' }}>
        <div className="flex items-center justify-between border-b border-g5 border-l-[3px] border-l-brand px-5 py-3.5">
          <div className="display text-[1.5rem] text-paper">Tuner chip</div>
          <button onClick={close} className="lbl hover:text-paper">[ESC] Close</button>
        </div>

        <div className="flex border-b border-g5">
          {TABS.map(t => (
            <button
              key={t}
              onClick={() => setTab(t)}
              className={`display flex-1 border-b-2 px-2 py-3 text-[1.05rem] tracking-[0.06em] ${
                tab === t ? 'border-brand text-brand' : 'border-transparent text-g3 hover:text-paper'
              }`}
            >
              {title(t)}{tabHasError(t) && <span className="ml-1.5" style={{ color: 'rgb(var(--err))' }}>!</span>}
            </button>
          ))}
        </div>

        <div className="uq-scroll grid flex-1 grid-cols-2 content-start gap-x-4 gap-y-3 overflow-y-auto p-5">
          {FIELDS[tab].map(f => {
            const raw = edits[f.id] ?? (stats[f.id] !== undefined ? String(stats[f.id]) : '')
            const bad = invalid(f, raw)
            return (
              <label
                key={f.id}
                className="block"
                onMouseEnter={() => setHint(f.description)}
                onMouseLeave={() => setHint('')}
              >
                <div className="lbl">{f.label}</div>
                <input
                  type="number"
                  value={raw}
                  min={f.min}
                  max={f.max}
                  step="any"
                  onChange={e => setEdits(prev => ({ ...prev, [f.id]: e.target.value }))}
                  onFocus={() => setHint(f.description)}
                  className="mt-1.5 h-10 w-full rounded-uq border border-g5 bg-g6 px-3 text-[0.95rem] tabular-nums text-paper outline-none focus:border-brand"
                  style={{ borderColor: bad ? 'rgb(var(--err))' : undefined }}
                />
                {bad && <div className="mt-1 text-[0.75rem]" style={{ color: 'rgb(var(--err))' }}>{f.min} to {f.max}</div>}
              </label>
            )
          })}
        </div>

        <div className="flex items-center gap-4 border-t border-g5 px-5 py-3.5">
          <button onClick={save} disabled={hasError} className="display h-11 rounded-uq bg-brand px-7 text-[1.1rem] tracking-[0.06em] text-on hover:bg-brand2 disabled:opacity-40">Save</button>
          <div className="min-h-[2.5rem] flex-1 text-center text-[0.9rem] leading-snug text-g2">{hint}</div>
          <button onClick={reset} className="display h-11 rounded-uq border border-g5 bg-g6 px-7 text-[1.1rem] tracking-[0.06em] text-paper hover:border-g4">Reset</button>
        </div>
      </div>
    </div>
  )
}
