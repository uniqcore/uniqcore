import { useCallback, useEffect, useRef, useState } from 'react'
import { debugData, fetchNui, useEscClose, useNuiMessage, useTheme } from '@uq/kit'

/*
 * Lua contract (client/powerstation.lua) - unchanged, fields are sent next to `action`:
 *   openThermite { amount }     NUI focus is given by Lua; amount = number of hits needed (5 to 10)
 * NUI callbacks: thermiteclick (every hit), thermitefailed, thermitesuccess, closethermite.
 *
 * Same game as before: a pointer sweeps the ring, click while it is on the dot. A miss fails, `amount` hits win, and the
 * whole attempt fails after 15 s (the red disc fills up). Esc only closes the UI: like before, the pending failure
 * still fires when the 15 s are over.
 */

const ROTATION_TIME = 15000
const SPEED = 3180 / ROTATION_TIME // degrees per ms
// old hit test: pointer and dot closer than 25 px on a 240 px ring, as an angle
const HIT_DEG = (2 * Math.asin(25 / 240) * 180) / Math.PI

debugData([{ action: 'openThermite', delay: 400, amount: 7 }])

const mod360 = (a: number) => ((a % 360) + 360) % 360
const gap = (a: number, b: number) => { const d = mod360(a - b); return d > 180 ? 360 - d : d }
const randomAngle = () => Math.random() * 360

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  const [open, setOpen] = useState(false)
  const [left, setLeft] = useState(0)
  const [run, setRun] = useState(0)

  const pointerEl = useRef<HTMLDivElement>(null)
  const targetEl = useRef<HTMLDivElement>(null)
  const g = useRef({ active: false, from: 0, t0: 0, dir: 1, target: 0, left: 0, kill: 0 as number | undefined })

  const angle = (now: number) => g.current.from + g.current.dir * SPEED * (now - g.current.t0)
  const setTarget = (deg: number) => {
    g.current.target = deg
    if (targetEl.current) targetEl.current.style.transform = `rotate(${deg}deg)`
  }

  const finish = useCallback((result: 'thermitefailed' | 'thermitesuccess') => {
    const s = g.current
    if (s.active) fetchNui(result)
    s.active = false
    window.clearTimeout(s.kill)
    setOpen(false)
    fetchNui('closethermite')
  }, [])

  useNuiMessage('openThermite', (m: any) => {
    const s = g.current
    const amount = Number(m.amount) || 5
    window.clearTimeout(s.kill)
    s.active = true
    s.left = amount
    s.from = 0
    s.dir = 1
    s.t0 = performance.now()
    s.kill = window.setTimeout(() => finish('thermitefailed'), ROTATION_TIME)
    setLeft(amount)
    setRun(r => r + 1)
    setOpen(true)
  })

  // the dot exists only after the render that opens the game
  useEffect(() => { if (run > 0) setTarget(randomAngle()) }, [run])

  // Esc closes the UI only (the failure is still reported when the timer runs out, as before)
  const close = useCallback(() => { setOpen(false); fetchNui('closethermite') }, [])
  useEscClose(close, open)

  useEffect(() => {
    if (!open) return
    let raf = 0
    const tick = () => {
      if (pointerEl.current) pointerEl.current.style.transform = `rotate(${angle(performance.now())}deg)`
      raf = requestAnimationFrame(tick)
    }
    tick()

    const onClick = () => {
      const s = g.current
      const now = performance.now()
      const here = angle(now)
      if (gap(here, s.target) >= HIT_DEG) return finish('thermitefailed')
      fetchNui('thermiteclick')
      s.left -= 1
      setLeft(s.left)
      if (s.left <= 0) return finish('thermitesuccess')
      setTarget(randomAngle())
      s.from = here // next sweep goes the other way
      s.t0 = now
      s.dir = -s.dir
    }
    window.addEventListener('click', onClick)
    return () => { cancelAnimationFrame(raf); window.removeEventListener('click', onClick) }
  }, [open, finish])

  if (!open) return null

  return (
    <div className="pointer-events-none fixed inset-0">
      <div className="absolute left-1/2 top-[20vh] h-[15rem] w-[15rem] -translate-x-1/2" style={{ animation: 'uq-rise .2s ease-out both' }}>
        <div className="absolute inset-0 rounded-full bg-g7/80" />
        <div key={run} className="absolute inset-0 rounded-full" style={{ background: 'rgb(var(--err) / .4)', animation: `uq-expand ${ROTATION_TIME}ms linear both` }} />
        <div className="absolute inset-0 rounded-full border-2 border-paper/80" />

        <div ref={targetEl} className="absolute inset-0">
          <div
            className="absolute left-1/2 top-0 h-[1.5rem] w-[1.5rem] -translate-x-1/2 -translate-y-1/2 rounded-full border-4 border-g7 bg-brand"
            style={{ animation: 'uq-pulse 1s ease-in-out infinite' }}
          />
        </div>
        <div ref={pointerEl} className="absolute inset-0">
          <div className="absolute left-1/2 top-0 h-[1.5rem] w-[0.75rem] -translate-x-1/2 -translate-y-1/2 rounded bg-paper" />
        </div>

        <div className="absolute inset-0 flex flex-col items-center justify-center text-center">
          <div className="display text-[2.6rem] text-paper">Click</div>
          <div className="mt-1 text-[0.85rem] text-g2">at the right time</div>
          <div className="lbl mt-3">{left} left</div>
        </div>
      </div>
    </div>
  )
}
