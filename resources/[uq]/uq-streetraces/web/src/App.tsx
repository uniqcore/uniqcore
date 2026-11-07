import { useState } from 'react'
import { debugData, useNuiMessage, useTheme } from '@uq/kit'

/*
 * Lua contract (client.lua) - unchanged, fields are sent next to `action`:
 *   SHOW_UI                                     show the panel, lights off
 *   HIDE_UI                                     fade the panel out
 *   COUNTDOWN { payload = 5..1 | 'GO' }         5..1: light (6 - n) turns red and stays red, 'GO': all lights green
 *   RESET                                       lights off
 *   UPDATE_RACE_INFO { racers, currency, prizepool }
 */

const LIGHTS = 5
type LightState = 'off' | 'red' | 'green'
type Info = { racers: number; currency: string; prizepool: number | string }

const COLORS: Record<Exclude<LightState, 'off'>, { bg: string; glow: string }> = {
  red: { bg: 'rgb(var(--err))', glow: '0 0 1.3rem rgb(var(--err) / .55)' },
  green: { bg: 'rgb(34 211 107)', glow: '0 0 1.3rem rgb(34 211 107 / .55)' },
}

const off = (): LightState[] => Array<LightState>(LIGHTS).fill('off')

debugData([
  { action: 'SHOW_UI', delay: 300 },
  { action: 'UPDATE_RACE_INFO', delay: 500, racers: 3, currency: '$', prizepool: 4500 },
  { action: 'COUNTDOWN', delay: 1200, payload: 5 },
  { action: 'COUNTDOWN', delay: 1900, payload: 4 },
  { action: 'COUNTDOWN', delay: 2600, payload: 3 },
  { action: 'COUNTDOWN', delay: 3300, payload: 2 },
  { action: 'COUNTDOWN', delay: 4000, payload: 1 },
  { action: 'COUNTDOWN', delay: 4700, payload: 'GO' },
  { action: 'HIDE_UI', delay: 7500 },
])

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui

  const [visible, setVisible] = useState(false) // fade-in 0.5 s, fade-out 1.5 s (same timing as before)
  const [lights, setLights] = useState<LightState[]>(off)
  const [info, setInfo] = useState<Info | null>(null)

  useNuiMessage('SHOW_UI', () => { setLights(off()); setVisible(true) })
  useNuiMessage('HIDE_UI', () => setVisible(false))
  useNuiMessage('RESET', () => setLights(off()))
  useNuiMessage<{ action: string; payload: number | 'GO' }>('COUNTDOWN', ({ payload }) => {
    if (payload === 'GO') return setLights(Array<LightState>(LIGHTS).fill('green'))
    const n = Number(payload)
    if (!Number.isInteger(n) || n < 1 || n > LIGHTS) return
    setLights(prev => prev.map((s, i) => (i === LIGHTS - n ? 'red' : s)))
  })
  useNuiMessage<{ action: string } & Info>('UPDATE_RACE_INFO', ({ racers, currency, prizepool }) =>
    setInfo({ racers: Number(racers) || 0, currency: String(currency ?? ''), prizepool }))

  const prize = info
    ? `${info.currency}${Number.isFinite(Number(info.prizepool)) ? Number(info.prizepool).toLocaleString('en-US') : info.prizepool}`
    : '—'

  return (
    <div
      className={`fixed left-1/2 top-[10vh] w-[26rem] -translate-x-1/2 transition-opacity ease-out ${
        visible ? 'opacity-100 duration-500' : 'pointer-events-none opacity-0 duration-[1500ms]'
      }`}
      aria-hidden={!visible}
    >
      <div className="flex justify-between rounded-uq border border-g5 bg-g7/95 px-5 py-4">
        {lights.map((state, i) => (
          <div key={i} className="relative h-[3.6rem] w-[3.6rem] rounded-full border border-g5 bg-g6">
            {state !== 'off' && (
              <div
                className="absolute inset-0 rounded-full"
                style={{ background: COLORS[state].bg, boxShadow: COLORS[state].glow, animation: 'uq-light .12s ease-out both' }}
              />
            )}
          </div>
        ))}
      </div>

      <div className="mt-2 grid grid-cols-2 gap-2">
        <div className="rounded-uq border border-g5 bg-g7/95 px-4 py-2.5">
          <div className="lbl">Racers</div>
          <div className="display mt-1 text-[1.6rem] tabular-nums text-paper">{info ? info.racers : '—'}</div>
        </div>
        <div className="rounded-uq border border-g5 bg-g7/95 px-4 py-2.5">
          <div className="lbl">Prize pool</div>
          <div className="display mt-1 text-[1.6rem] tabular-nums text-brand">{prize}</div>
        </div>
      </div>
    </div>
  )
}
