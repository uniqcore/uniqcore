import { useCallback, useEffect, useRef, useState } from 'react'
import { debugData, fetchNui, useEscClose, useNuiMessage, useTheme } from '@uq/kit'

/*
 * Lua contract (client.lua) - unchanged, fields are sent next to `action`:
 *   ui { toggle }              lockpick game on / off (NUI focus is given by Lua)
 *   openKeypad                 safe PIN keypad (NUI focus is given by Lua)
 *   closeKeypad { error }      Lua answered TryCombination: error = true when the code was wrong
 *   openPadlock { combination } / closePadlock   dial padlock (nothing in Lua sends these today, kept for parity)
 *   kekw                       old easter egg that painted a meme image from a CDN, intentionally a no-op now
 * NUI callbacks: success, fail, exit (lockpick) - TryCombination, PadLockClose, CombinationFail (keypad) -
 *                callcops, PadLockSuccess, PadLockClose (padlock).
 */

type Mode = 'none' | 'lockpick' | 'keypad' | 'padlock'

debugData([{ action: 'ui', toggle: true, delay: 400 }])

const clamp = (v: number, min: number, max: number) => Math.min(Math.max(v, min), max)
const convertRange = (v: number, oMin: number, oMax: number, nMin: number, nMax: number) =>
  ((v - oMin) * (nMax - nMin)) / (oMax - oMin) + nMin

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  const [mode, setMode] = useState<Mode>('none')
  const [session, setSession] = useState(0) // remounts the lockpick: every attempt is a fresh lock
  const [combo, setCombo] = useState<number[]>([])

  const closeKeypad = useCallback((error = false) => {
    setMode(m => (m === 'keypad' ? 'none' : m))
    fetchNui('PadLockClose')
    if (error) fetchNui('CombinationFail')
  }, [])

  const closePadlock = useCallback(() => {
    setMode(m => (m === 'padlock' ? 'none' : m))
    fetchNui('PadLockClose')
  }, [])

  useNuiMessage('ui', (m: any) => {
    if (m.toggle) { setSession(s => s + 1); setMode('lockpick') }
    else setMode(cur => (cur === 'lockpick' ? 'none' : cur))
  })
  useNuiMessage('openKeypad', () => setMode('keypad'))
  // Lua answers TryCombination with closeKeypad. Only a wrong code (error === true) plays the fail sound.
  useNuiMessage('closeKeypad', (m: any) => closeKeypad(m.error === true))
  useNuiMessage('openPadlock', (m: any) => { setCombo(Array.isArray(m.combination) ? m.combination.map(Number) : []); setMode('padlock') })
  useNuiMessage('closePadlock', () => closePadlock())
  useNuiMessage('kekw', () => {})

  const esc = useCallback(() => {
    if (mode === 'lockpick') fetchNui('exit')
    else if (mode === 'keypad') closeKeypad()
    else if (mode === 'padlock') closePadlock()
  }, [mode, closeKeypad, closePadlock])
  useEscClose(esc, mode !== 'none')

  if (mode === 'lockpick') return <Lockpick key={session} />
  if (mode === 'keypad') return <Keypad onSubmit={code => { setMode('none'); fetchNui('TryCombination', { combination: code }) }} />
  if (mode === 'padlock') return <Padlock combo={combo} onDone={closePadlock} />
  return null
}

/* ------------------------------------------------------------------------------------------------ lockpick */

const MIN_ROT = -90
const MAX_ROT = 90
const MOUSE_SMOOTHING = 2
const KEY_REPEAT_RATE = 25 // ms
const CYL_ROT_SPEED = 3
const PIN_DAMAGE = 20
const PIN_DAMAGE_INTERVAL = 150 // ms
const SOLVE_PADDING = 4
const MAX_DIST_FROM_SOLVE = 45
const NUM_PINS = 1
const PUSH_KEYS = ['KeyW', 'KeyA', 'KeyS', 'KeyD', 'ArrowLeft', 'ArrowRight']

/*
 * Same game as before: the mouse aims the pick (-90..90), holding W/A/S/D or the arrows turns the lock. The closer the pick
 * is to the hidden sweet spot, the further the lock turns; pushing past that point damages the pick, five hits break it.
 * Turning all the way opens the lock. Each attempt gets a new sweet spot.
 */
function Lockpick() {
  const cylEl = useRef<SVGGElement>(null)
  const pinEl = useRef<SVGGElement>(null)
  const [health, setHealth] = useState(100)
  const [broken, setBroken] = useState(false)

  useEffect(() => {
    const s = {
      solve: Math.random() * 180 - 90,
      pinRot: 0, cylRot: 0, lastX: 0, pushing: false, over: false, paused: false,
      health: 100, lastDamaged: 0, pins: NUM_PINS, iv: 0,
    }
    const timers: number[] = []
    const later = (fn: () => void, ms: number) => { timers.push(window.setTimeout(fn, ms)) }

    const apply = (pinDeg = s.pinRot) => {
      if (pinEl.current) pinEl.current.style.transform = `rotate(${pinDeg}deg)`
      if (cylEl.current) cylEl.current.style.transform = `rotate(${s.cylRot}deg)`
    }

    const reset = () => {
      s.cylRot = 0; s.pinRot = 0; s.health = 100
      setHealth(100); setBroken(false); apply()
    }

    const unlock = () => {
      s.over = true
      fetchNui('success')
    }

    const outOfPins = () => {
      s.over = true
      fetchNui('fail')
      later(reset, 250)
    }

    const breakPin = () => {
      s.paused = true
      window.clearInterval(s.iv)
      s.pins -= 1
      setBroken(true)
      later(() => {
        if (s.pins > 0) { s.paused = false; reset() } else outOfPins()
      }, 700)
    }

    const damagePin = () => {
      if (s.lastDamaged && Date.now() - s.lastDamaged <= PIN_DAMAGE_INTERVAL) return
      s.health -= PIN_DAMAGE
      s.lastDamaged = Date.now()
      setHealth(Math.max(s.health, 0))
      apply(s.pinRot - 2) // jiggle
      later(() => apply(), PIN_DAMAGE_INTERVAL / 4)
      if (s.health <= 0) breakPin()
    }

    const pushCyl = () => {
      window.clearInterval(s.iv)
      s.pushing = true
      const dist = clamp(Math.abs(s.pinRot - s.solve) - SOLVE_PADDING, 0, MAX_DIST_FROM_SOLVE)
      // how far the lock may turn before the pick takes damage; a sliver is always allowed so it never feels dead
      const allowance = convertRange(dist, 0, MAX_DIST_FROM_SOLVE, 1, 0.02) * MAX_ROT
      s.iv = window.setInterval(() => {
        s.cylRot += CYL_ROT_SPEED
        if (s.cylRot >= MAX_ROT) {
          s.cylRot = MAX_ROT
          window.clearInterval(s.iv)
          unlock()
        } else if (s.cylRot >= allowance) {
          s.cylRot = allowance
          damagePin()
        }
        apply()
      }, KEY_REPEAT_RATE)
    }

    const unpushCyl = () => {
      s.pushing = false
      window.clearInterval(s.iv)
      s.iv = window.setInterval(() => {
        s.cylRot = Math.max(s.cylRot - CYL_ROT_SPEED, 0)
        apply()
        if (s.cylRot <= 0) window.clearInterval(s.iv)
      }, KEY_REPEAT_RATE)
    }

    const onMove = (e: MouseEvent) => {
      if (s.lastX && !s.over && !s.paused) {
        s.pinRot = clamp(s.pinRot + (e.clientX - s.lastX) / MOUSE_SMOOTHING, MIN_ROT, MAX_ROT)
        apply()
      }
      s.lastX = e.clientX
    }
    const onLeave = () => { s.lastX = 0 }
    const onDown = (e: KeyboardEvent) => { if (PUSH_KEYS.includes(e.code) && !s.pushing && !s.over && !s.paused) pushCyl() }
    const onUp = (e: KeyboardEvent) => { if (PUSH_KEYS.includes(e.code) && !s.over) unpushCyl() }

    window.addEventListener('mousemove', onMove)
    document.addEventListener('mouseleave', onLeave)
    window.addEventListener('keydown', onDown)
    window.addEventListener('keyup', onUp)
    return () => {
      window.clearInterval(s.iv)
      timers.forEach(window.clearTimeout)
      window.removeEventListener('mousemove', onMove)
      document.removeEventListener('mouseleave', onLeave)
      window.removeEventListener('keydown', onDown)
      window.removeEventListener('keyup', onUp)
    }
  }, [])

  const pivot = { transformOrigin: '100px 128px' }
  const half = (anim: string) => ({ transformBox: 'fill-box' as const, transformOrigin: 'center', animation: broken ? `${anim} .7s ease-in both` : undefined })

  return (
    <div className="pointer-events-none fixed inset-0">
      <div
        className="absolute left-1/2 top-[7vh] w-[19rem] -translate-x-1/2 rounded-uq border border-g5 bg-g7/95 p-4"
        style={{ animation: 'uq-rise .2s ease-out both' }}
      >
        <div className="flex items-end justify-between">
          <div className="display text-[1.5rem]">Lockpick</div>
          <div className="lbl">Pick durability</div>
        </div>
        <div className="mt-2 flex gap-1">
          {[0, 1, 2, 3, 4].map(i => (
            <div key={i} className={`h-[0.3rem] flex-1 rounded-full transition-colors ${health > i * PIN_DAMAGE ? 'bg-brand' : 'bg-g5'}`} />
          ))}
        </div>

        <svg viewBox="0 0 200 200" className="mx-auto mt-3 block h-[15rem] w-[15rem]">
          <circle cx="100" cy="100" r="94" className="fill-g6 stroke-g5" strokeWidth="2" />
          <circle cx="100" cy="100" r="80" className="fill-g7 stroke-g4" strokeWidth="1" />
          <g ref={cylEl} style={{ transformOrigin: '100px 100px' }}>
            <circle cx="100" cy="100" r="64" className="fill-g6 stroke-g4" strokeWidth="2" />
            <circle cx="100" cy="100" r="52" className="fill-none stroke-g5" strokeWidth="1" />
            <rect x="92" y="86" width="16" height="46" rx="6" className="fill-g7 stroke-g4" strokeWidth="1.5" />
            <rect x="97" y="124" width="82" height="7" rx="3.5" fill="rgb(var(--brand))" />
            <rect x="172" y="118" width="7" height="13" rx="3" fill="rgb(var(--brand))" />
          </g>
          <g ref={pinEl} style={pivot}>
            <g style={half('uq-fly-a')}>
              <path d="M99 89 L100 48 L101 89 Z" fill="rgb(var(--paper))" />
            </g>
            <g style={half('uq-fly-b')}>
              <path d="M98.2 128 L98.8 89 L101.2 89 L101.8 128 Z" fill="rgb(var(--g2))" />
              <circle cx="100" cy="128" r="3.5" className="fill-g7 stroke-g2" strokeWidth="1.5" />
            </g>
          </g>
        </svg>

        <div className="mt-3 flex items-center justify-between text-[0.8rem] text-g3">
          <span>Mouse aims the pick</span>
          <span className="flex items-center gap-1"><Key>A</Key><Key>D</Key> turn the lock</span>
        </div>
        <div className="mt-1 text-right text-[0.8rem] text-g3"><Key>Esc</Key> cancel</div>
      </div>
    </div>
  )
}

function Key({ children }: { children: React.ReactNode }) {
  return <kbd className="rounded border border-g5 bg-g6 px-1.5 py-[0.1rem] font-sans text-[0.7rem] text-g2">{children}</kbd>
}

/* ------------------------------------------------------------------------------------------------ keypad */

const PIN_LENGTH = 4

function Keypad({ onSubmit }: { onSubmit: (code: string) => void }) {
  const [code, setCode] = useState('')
  const add = useCallback((d: string) => setCode(c => (c.length < PIN_LENGTH ? c + d : c)), [])
  const clear = useCallback(() => setCode(''), [])
  // an empty code is never sent: Lua would not answer it and the focus would stay on a hidden keypad
  const enter = useCallback(() => { if (code) onSubmit(code) }, [code, onSubmit])

  useEffect(() => {
    const h = (e: KeyboardEvent) => {
      if (/^[0-9]$/.test(e.key)) add(e.key)
      else if (e.key === 'Backspace') setCode(c => c.slice(0, -1))
      else if (e.key === 'Enter') enter()
    }
    window.addEventListener('keydown', h)
    return () => window.removeEventListener('keydown', h)
  }, [add, enter])

  const pad = 'display h-[3.2rem] rounded-uq border border-g5 bg-g6 text-[1.5rem] text-paper transition-colors hover:border-brand hover:bg-g5 active:bg-g4'

  return (
    <div className="pointer-events-none fixed inset-0">
      <div
        className="pointer-events-auto absolute left-1/2 top-1/2 w-[17rem] -translate-x-1/2 -translate-y-1/2 rounded-uq border border-g5 bg-g7/95 p-4"
        style={{ animation: 'uq-rise .2s ease-out both' }}
      >
        <div className="flex items-end justify-between">
          <div className="display text-[1.5rem]">Safe</div>
          <div className="lbl">Enter code</div>
        </div>

        <div className="mt-3 flex gap-2">
          {Array.from({ length: PIN_LENGTH }, (_, i) => (
            <div key={i} className={`flex h-[3rem] flex-1 items-center justify-center rounded-uq border bg-g6 ${i < code.length ? 'border-brand' : 'border-g5'}`}>
              {i < code.length && <div className="h-[0.7rem] w-[0.7rem] rounded-full bg-brand" />}
            </div>
          ))}
        </div>

        <div className="mt-3 grid grid-cols-3 gap-2">
          {['1', '2', '3', '4', '5', '6', '7', '8', '9'].map(d => (
            <button key={d} onClick={() => add(d)} className={pad}>{d}</button>
          ))}
          <button onClick={clear} className={`${pad} !text-[1rem] !text-g2`}>Clear</button>
          <button onClick={() => add('0')} className={pad}>0</button>
          <button
            onClick={enter}
            disabled={!code}
            className="display h-[3.2rem] rounded-uq bg-brand text-[1rem] tracking-[0.06em] text-on transition-opacity hover:bg-brand2 disabled:opacity-40 disabled:hover:bg-brand"
          >
            Enter
          </button>
        </div>
        <div className="mt-3 text-right text-[0.8rem] text-g3"><Key>Esc</Key> close</div>
      </div>
    </div>
  )
}

/* ------------------------------------------------------------------------------------------------ padlock */

const TICKS = 40
const TICK_DEG = 360 / TICKS
const NUMBER_OFFSET = 0.5 // how far the arrow may be from a number, in ticks

const norm360 = (a: number) => ((a % 360) + 360) % 360
const angleGap = (a: number, b: number) => { const d = norm360(a - b); return d > 180 ? 360 - d : d }

/*
 * Turn the dial (drag it) and release when the arrow is on the next number of the combination. Value `v` sits `v * 9` degrees
 * clockwise from the top of the dial, so the number under the arrow is always the one that is checked.
 */
function Padlock({ combo, onDone }: { combo: number[]; onDone: () => void }) {
  const dialEl = useRef<SVGGElement>(null)
  const svgEl = useRef<SVGSVGElement>(null)
  const g = useRef({ theta: 0, dragging: false, startAngle: 0, startTheta: 0, found: 0 })
  const [found, setFound] = useState(0)

  const pointerAngle = (e: React.PointerEvent) => {
    const r = svgEl.current!.getBoundingClientRect()
    return (Math.atan2(e.clientY - (r.top + r.height / 2), e.clientX - (r.left + r.width / 2)) * 180) / Math.PI
  }

  const check = () => {
    const s = g.current
    if (s.found >= combo.length) return
    const here = norm360(-Math.round(s.theta)) // dial angle under the arrow
    if (angleGap(here, combo[s.found] * TICK_DEG) >= NUMBER_OFFSET * TICK_DEG) return
    s.found += 1
    setFound(s.found)
    fetchNui('callcops')
    if (s.found === combo.length) { fetchNui('PadLockSuccess'); onDone() }
  }

  return (
    <div className="pointer-events-none fixed inset-0">
      <div
        className="pointer-events-auto absolute left-1/2 top-1/2 w-[21rem] -translate-x-1/2 -translate-y-1/2 rounded-uq border border-g5 bg-g7/95 p-4"
        style={{ animation: 'uq-rise .2s ease-out both' }}
      >
        <div className="flex items-end justify-between">
          <div className="display text-[1.5rem]">Padlock</div>
          <div className="lbl">{found} / {combo.length}</div>
        </div>
        <div className="mt-2 flex gap-1">
          {combo.map((_, i) => <div key={i} className={`h-[0.3rem] flex-1 rounded-full transition-colors ${i < found ? 'bg-brand' : 'bg-g5'}`} />)}
        </div>

        <svg ref={svgEl} viewBox="-120 -122 240 228" className="mx-auto mt-3 block h-[17rem] w-[18rem] touch-none">
          <path d="M-8 -118 L8 -118 L0 -104 Z" fill="rgb(var(--brand))" />
          <g
            ref={dialEl}
            className="cursor-grab active:cursor-grabbing"
            style={{ transformOrigin: '0px 0px' }}
            onPointerDown={e => {
              e.currentTarget.setPointerCapture(e.pointerId)
              const s = g.current
              s.dragging = true; s.startAngle = pointerAngle(e); s.startTheta = s.theta
            }}
            onPointerMove={e => {
              const s = g.current
              if (!s.dragging) return
              s.theta = s.startTheta + (pointerAngle(e) - s.startAngle)
              if (dialEl.current) dialEl.current.style.transform = `rotate(${s.theta}deg)`
            }}
            onPointerUp={() => { g.current.dragging = false; check() }}
          >
            <circle r="100" className="fill-g6 stroke-g5" strokeWidth="2" />
            <circle r="50" className="fill-g7 stroke-g4" strokeWidth="1.5" />
            {Array.from({ length: TICKS }, (_, v) => (
              <g key={v} transform={`rotate(${v * TICK_DEG})`}>
                <line x1="0" y1="-98" x2="0" y2={v % 5 === 0 ? -84 : -92} className={v % 5 === 0 ? 'stroke-paper' : 'stroke-g3'} strokeWidth={v % 5 === 0 ? 2 : 1.2} />
                {v % 5 === 0 && (
                  <text x="0" y="-70" textAnchor="middle" className="fill-g2" fontSize="11" fontWeight="600">{v}</text>
                )}
              </g>
            ))}
          </g>
        </svg>

        <div className="mt-2 flex items-center justify-between text-[0.8rem] text-g3">
          <span>Drag the dial, release on the number</span>
          <span><Key>Esc</Key> close</span>
        </div>
      </div>
    </div>
  )
}
