import { useCallback, useEffect, useRef, useState } from 'react'
import { debugData, fetchNui, useNuiMessage } from '@uq/kit'

/*
 * Lua contract (client/main.lua) - unchanged, fields are sent next to `action`:
 *   ui { radial, items, toggle, keybind }   radial = true: open the menu with `items`, radial = false: close it
 * NUI callbacks: closeRadial { delay } (menu closed) and selectItem { itemData } (an item without sub items was chosen).
 *
 * Behavior kept from the old RadialMenu.js: sector layout and numbering (same angle tables), mouse wheel changes the selection, keys 1-9 pick an item,
 * Backspace / center = back (or close at the top level), Esc closes everything, hold mode closes on key release, toggle mode on the next key press.
 */

interface Item {
  id?: string
  title?: string
  icon?: string
  items?: Item[]
  shouldClose?: boolean | null
  [key: string]: unknown
}
interface UiMsg { action: string; radial?: boolean; items?: Item[] | Record<string, Item>; toggle?: boolean; keybind?: string }
interface Level { key: number; items: Item[]; ready: boolean; leaving: boolean }

debugData([
  {
    action: 'ui', delay: 400, radial: true, toggle: false, keybind: 'F1',
    items: [
      { id: 'citizen', title: 'Citizen', icon: 'user', items: [{ id: 'givenum', title: 'Give Contact Details', icon: 'address-book', shouldClose: true }, { id: 'trunk', title: 'Get In Trunk', icon: 'car', shouldClose: true }] },
      { id: 'vehicle', title: 'Vehicle', icon: 'car', items: [{ id: 'doors', title: 'Doors', icon: 'door-open', shouldClose: true }] },
      { id: 'job', title: 'Job', icon: 'briefcase', shouldClose: true },
      { id: 'ems', title: 'Emergency', icon: 'truck-medical', shouldClose: true },
      { id: 'hands', title: 'Interaction', icon: 'hand', shouldClose: true },
      { id: 'clothing', title: 'Clothing', icon: 'shirt', shouldClose: true },
    ],
  },
])

/* ---- geometry (same math as the old RadialMenu.js, so the layout does not change) ---- */
const RADIUS = 55
const INNER = 18
const SPACE = 3.5
const MIN_SECTORS = 3
const SIZE_REM = 23.4375 // 375px at 1080p

const rad = (d: number) => d * (Math.PI / 180)
const at = (deg: number, len: number) => ({ x: Math.sin(rad(deg)) * len, y: Math.cos(rad(deg)) * len })
const num = (n: number) => +n.toFixed(4)
const pt = (p: { x: number; y: number }) => `${num(p.x)} ${num(p.y)}`

interface Sector { index: number; item: Item | null; cx: number; cy: number; d: string; transform: string }

function loopIndex(index: number, length: number) {
  if (index < 0) index = length + index
  if (index >= length) index -= length
  return index < length ? index : -1
}

function sectorsFor(items: Item[]): Sector[] {
  const n = items.length
  const count = Math.max(n, MIN_SECTORS)
  const step = 360 / count
  const shift = n === 4 ? step / 2 + 136 : n === 5 ? step / 2 + 145 : step / 2 + 241
  const offset = n < count ? ([1, 2, 3].includes(n) ? -2 : -1) : -1

  const circle = Math.PI * 2 * RADIUS
  const scale = (RADIUS - (RADIUS - (circle - SPACE * count) / (Math.PI * 2))) / RADIUS

  const out: Sector[] = []
  for (let i = 0; i < count; i++) {
    const start = shift + step * i
    const end = shift + step * (i + 0.99)
    const index = loopIndex(count - i + offset, count)
    const item = index >= 0 && index < n ? items[index] : null

    const c = at((start + end) / 2, INNER + (RADIUS - INNER) / 2)
    const rScaled = RADIUS * (1 / scale)
    const diff = RADIUS - INNER
    const innerScaled = (INNER + (diff - diff * scale) / 2) * (1 / scale)
    const d =
      `M${pt(at(start, RADIUS))}A${rScaled} ${rScaled} 0 0 0${pt(at(end, RADIUS))}` +
      `L${pt(at(end, INNER))}A${innerScaled} ${innerScaled} 0 0 1 ${pt(at(start, INNER))}Z`

    out.push({
      index, item, cx: c.x, cy: c.y, d,
      transform: `translate(${num((1 - scale) * c.x)} ,${num((1 - scale) * c.y)}) scale(${num(scale)})`,
    })
  }
  return out
}

/* ---- icons: Font Awesome by name (the old menu used bare names like 'user'); unknown names fall back to a question mark ---- */
const iconCache = new Map<string, boolean>()
function iconExists(name: string) {
  const hit = iconCache.get(name)
  if (hit !== undefined) return hit
  const el = document.createElement('i')
  el.className = `fa-solid fa-${name}`
  el.style.cssText = 'position:absolute;visibility:hidden'
  document.body.appendChild(el)
  const content = getComputedStyle(el, '::before').content
  document.body.removeChild(el)
  const ok = !!content && content !== 'none' && content !== 'normal' && content !== '""'
  iconCache.set(name, ok)
  return ok
}

function Icon({ name, className = '' }: { name: string; className?: string }) {
  const cls = /\s/.test(name) ? name : `fa-solid fa-${iconExists(name) ? name : 'circle-question'}`
  return <i className={`${cls} ${className}`} />
}

const asList = (v: Item[] | Record<string, Item> | undefined | null): Item[] => (Array.isArray(v) ? v : Object.values(v ?? {}))

let levelKey = 0
const newLevel = (items: Item[]): Level => ({ key: ++levelKey, items, ready: false, leaving: false })

export function Radial() {
  const [levels, setLevels] = useState<Level[]>([])
  const [sel, setSel] = useState(0)
  const [shown, setShown] = useState(false) // highlight is only drawn after the player moved the mouse / wheel
  const [centerHot, setCenterHot] = useState(false)
  const settings = useRef({ toggle: false, keybind: '' })
  const timers = useRef<number[]>([])
  const api = useRef<{ close: (delay?: boolean) => void; back: () => void; pick: (i: number) => void; wheel: (d: number) => void; open: () => boolean }>()

  const later = (fn: () => void, ms: number) => { timers.current.push(window.setTimeout(fn, ms)) }
  useEffect(() => () => timers.current.forEach(clearTimeout), [])

  const active = levels.filter(l => !l.leaving)
  const top = active[active.length - 1]

  const reset = () => { setSel(0); setShown(false); setCenterHot(false) }

  const markReady = (key: number) => later(() => setLevels(ls => ls.map(l => (l.key === key ? { ...l, ready: true } : l))), 10)

  const close = (delay?: boolean) => {
    if (!active.length) return
    fetchNui('closeRadial', { delay })
    setLevels(ls => ls.map(l => ({ ...l, leaving: true })))
    later(() => setLevels(ls => ls.filter(l => !l.leaving)), 110)
    reset()
  }

  const onClick = (item: Item) => {
    if (item.shouldClose) close(true)
    if (item.items == null && item.shouldClose != null) fetchNui('selectItem', { itemData: item })
  }

  const choose = (item: Item) => {
    if (item.items) {
      const level = newLevel(asList(item.items))
      setLevels(ls => [...ls, level])
      markReady(level.key)
      reset()
    }
    onClick(item)
  }

  const back = () => {
    if (active.length > 1) {
      const key = top.key
      setLevels(ls => ls.map(l => (l.key === key ? { ...l, leaving: true } : l)))
      later(() => setLevels(ls => ls.filter(l => l.key !== key)), 110)
      reset()
    } else close()
  }

  const pick = (i: number) => { const item = top?.items[i]; if (item) choose(item) }

  const wheel = (delta: number) => {
    if (!top) return
    const n = top.items.length
    if (!n) return
    let s = sel < 0 ? 0 : sel
    s += delta
    if (s < 0) s = n + s
    else if (s >= n) s -= n
    setSel(s); setShown(true)
  }

  api.current = { close, back, pick, wheel, open: () => !!top }

  useNuiMessage<UiMsg>('ui', m => {
    settings.current = { toggle: !!m.toggle, keybind: m.keybind ?? '' }
    if (m.radial) {
      const level = newLevel(asList(m.items))
      setLevels([level]); markReady(level.key); reset()
    } else api.current?.close(true)
  })

  useEffect(() => {
    const is = (e: KeyboardEvent) => !!settings.current.keybind && e.key.toLowerCase() === settings.current.keybind.toLowerCase()
    const down = (e: KeyboardEvent) => {
      const a = api.current
      if (!a?.open()) return
      if (settings.current.toggle && is(e)) return a.close()
      if (e.key === 'Escape') return a.close()
      if (e.key === 'Backspace') { e.preventDefault(); return a.back() }
      if (/^[1-9]$/.test(e.key)) a.pick(parseInt(e.key, 10) - 1)
    }
    const up = (e: KeyboardEvent) => { if (!settings.current.toggle && is(e) && api.current?.open()) api.current.close() }
    const wheelEv = (e: WheelEvent) => api.current?.open() && api.current.wheel(-e.deltaY > 0 ? 1 : -1)
    window.addEventListener('keydown', down)
    window.addEventListener('keyup', up)
    document.addEventListener('wheel', wheelEv)
    return () => { window.removeEventListener('keydown', down); window.removeEventListener('keyup', up); document.removeEventListener('wheel', wheelEv) }
  }, [])

  if (!levels.length) return null

  const nested = active.length > 1

  return (
    <div className="fixed" style={{ left: '50%', top: '30%', width: `${SIZE_REM}rem`, height: `${SIZE_REM}rem`, transform: 'translateX(-50%)' }}>
      {levels.map(level => {
        const isTop = level === top
        const state = level.leaving || !level.ready ? 'inner' : isTop ? 'menu' : 'outer'
        const sectors = sectorsFor(level.items)
        const hot = isTop && shown ? sel : -1
        return (
          <div
            key={level.key}
            className="absolute inset-0"
            style={{
              transition: 'transform .1s ease-out, opacity .1s ease-out',
              transform: state === 'inner' ? 'scale(.66) rotate(-10deg)' : 'none',
              opacity: state === 'menu' ? 1 : 0,
              pointerEvents: state === 'menu' ? 'auto' : 'none',
            }}
          >
            <svg viewBox="-50 -50 100 100" className="absolute inset-0 h-full w-full overflow-visible">
              {sectors.map((s, i) =>
                s.item ? (
                  <g
                    key={i}
                    transform={s.transform}
                    className="cursor-pointer"
                    onMouseEnter={() => { setSel(s.index); setShown(true) }}
                    onMouseLeave={() => setShown(false)}
                    onMouseDown={() => setSel(s.index)}
                    onClick={() => s.item && choose(s.item)}
                  >
                    <path d={s.d} className={`transition-colors duration-100 ${hot === s.index ? 'fill-brand' : 'fill-g7/90'}`} />
                  </g>
                ) : (
                  <g key={i} transform={s.transform}><path d={s.d} className="fill-g7/50" /></g>
                ),
              )}
              <circle
                r={INNER - SPACE}
                strokeWidth={0.7}
                className={`cursor-pointer stroke-brand transition-colors duration-100 ${isTop && centerHot ? 'fill-brand' : 'fill-g7/90'}`}
                onMouseEnter={() => setCenterHot(true)}
                onMouseLeave={() => setCenterHot(false)}
                onClick={() => (isTop ? back() : undefined)}
              />
            </svg>

            <div className="pointer-events-none absolute inset-0">
              {sectors.map((s, i) =>
                s.item ? (
                  <div
                    key={i}
                    className={`absolute flex w-[5rem] -translate-x-1/2 -translate-y-1/2 flex-col items-center gap-[0.2rem] text-center transition-colors duration-100 ${hot === s.index ? 'text-on' : 'text-paper'}`}
                    style={{ left: `${50 + s.cx}%`, top: `${50 + s.cy}%` }}
                  >
                    {s.item.icon && <Icon name={s.item.icon} className="text-[1.15rem]" />}
                    {s.item.title && <span className="display text-[0.8rem] leading-[1.05] tracking-[0.04em]">{String(s.item.title)}</span>}
                  </div>
                ) : null,
              )}
              <div className={`absolute left-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2 transition-colors duration-100 ${isTop && centerHot ? 'text-on' : 'text-paper'}`}>
                <Icon name={nested && isTop ? 'arrow-left' : 'circle-xmark'} className="text-[1.15rem]" />
              </div>
            </div>
          </div>
        )
      })}
    </div>
  )
}
