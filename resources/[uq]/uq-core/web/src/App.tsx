import { useCallback, useEffect, useRef, useState } from 'react'
import { debugData, fetchNui, useNuiEvent, useNuiMessage, useTheme } from '@uq/kit'

/*
 * Lua contract (client/functions.lua, client/drawtext.lua) - unchanged. A HUD only: Lua gives no NUI focus.
 *   notify { text | text, caption, type, length }    fields next to `action`; text / caption may contain HTML (<br>, <strong>), like before
 *   DRAW_TEXT / CHANGE_TEXT { data = { text, position } }, HIDE_TEXT, KEY_PRESSED      position: left | right | top
 * NUI callback: getNotifyConfig -> UQCore.Config.Notify ({ NotificationStyling = { position, progress }, VariantDefinitions }).
 * `group` and the `icon` field of a notify message were never used by the old UI and still are not.
 */

debugData([
  { action: 'notify', text: 'You received $500', type: 'success', length: 8000, delay: 400 },
  { action: 'notify', text: 'Something went wrong', caption: 'Try again in a moment', type: 'error', length: 8000, delay: 700 },
  { action: 'DRAW_TEXT', data: { text: '<strong>[E]</strong> Open stash', position: 'left' }, delay: 900 },
])

/* ------------------------------------------------------------------------------------------------ notify */

interface Variant { classes: string; icon: string }
interface NotifyConfig { NotificationStyling: { position: string; progress: boolean }; VariantDefinitions: Record<string, Variant> }

const DEFAULT_CONFIG: NotifyConfig = {
  NotificationStyling: { position: 'right', progress: true },
  VariantDefinitions: {
    success: { classes: 'success', icon: 'check_circle' },
    primary: { classes: 'primary', icon: 'notifications' },
    warning: { classes: 'warning', icon: 'warning' },
    error: { classes: 'error', icon: 'error' },
    police: { classes: 'police', icon: 'local_police' },
    ambulance: { classes: 'ambulance', icon: 'fas fa-ambulance' },
  },
}

// accent per variant `classes` value; primary / error follow the player's theme, unknown classes fall back to the brand color
const ACCENT: Record<string, string> = {
  success: '70 200 110', warning: '240 180 50', police: '70 140 255', ambulance: '30 190 190',
  primary: 'var(--brand)', error: 'var(--err)',
}

const POSITION: Record<string, string> = {
  'top-left': 'left-[1rem] top-[1rem]',
  'top-right': 'right-[1rem] top-[1rem]',
  top: 'left-1/2 top-[1rem] -translate-x-1/2',
  'bottom-left': 'bottom-[1rem] left-[1rem]',
  'bottom-right': 'bottom-[1rem] right-[1rem]',
  bottom: 'bottom-[1rem] left-1/2 -translate-x-1/2',
  left: 'left-[1rem] top-1/2 -translate-y-1/2',
  right: 'right-[1rem] top-1/2 -translate-y-1/2',
  center: 'left-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2',
}

interface Item { id: number; html: string; caption: string; variant: Variant; duration: number; progress: boolean; show: boolean }

let nextId = 1

function Notifications() {
  const [cfg, setCfg] = useState<NotifyConfig>(DEFAULT_CONFIG)
  const [items, setItems] = useState<Item[]>([])
  const cfgPromise = useRef<Promise<NotifyConfig> | null>(null)

  // the config comes from Lua; anything missing or a failed request falls back to the defaults
  const loadConfig = useCallback(() => {
    cfgPromise.current ??= fetchNui<Partial<NotifyConfig>>('getNotifyConfig', {})
      .then((c): NotifyConfig => {
        const merged: NotifyConfig = {
          NotificationStyling: { ...DEFAULT_CONFIG.NotificationStyling, ...(c?.NotificationStyling ?? {}) },
          VariantDefinitions: c?.VariantDefinitions ?? DEFAULT_CONFIG.VariantDefinitions,
        }
        setCfg(merged)
        return merged
      })
      .catch(() => DEFAULT_CONFIG)
    return cfgPromise.current
  }, [])

  useEffect(() => { void loadConfig() }, [loadConfig])

  useNuiMessage('notify', async (m: any) => {
    const c = await loadConfig()
    const duration = m.length ?? 5000
    const variant = c.VariantDefinitions[m.type ?? 'primary'] ?? c.VariantDefinitions.primary ?? DEFAULT_CONFIG.VariantDefinitions.primary
    const id = nextId++
    const item: Item = {
      id, html: String(m.text ?? ''), caption: m.caption ? String(m.caption) : '', variant, duration,
      progress: c.NotificationStyling.progress && duration > 0, show: false,
    }
    setItems(list => [...list, item])
    window.setTimeout(() => setItems(list => list.map(i => (i.id === id ? { ...i, show: true } : i))), 10)
    if (duration > 0) {
      window.setTimeout(() => setItems(list => list.map(i => (i.id === id ? { ...i, show: false } : i))), duration)
      window.setTimeout(() => setItems(list => list.filter(i => i.id !== id)), duration + 350)
    }
  })

  const pos = cfg.NotificationStyling.position ?? 'right'
  const side = pos.includes('left') ? '-1rem' : '1rem'

  return (
    <div
      id="notify"
      className={`pointer-events-none fixed z-50 flex max-w-[25rem] gap-2 ${pos.startsWith('bottom') ? 'flex-col-reverse' : 'flex-col'} ${POSITION[pos] ?? POSITION.right}`}
    >
      {items.map(i => {
        const accent = ACCENT[i.variant.classes] ?? 'var(--brand)'
        const fa = i.variant.icon.startsWith('fa')
        return (
          <div
            key={i.id}
            className="relative flex min-w-[17.5rem] items-start gap-3 overflow-hidden rounded-uq border border-g5 bg-g7/95 px-4 py-3 transition-[opacity,transform]"
            style={{
              ['--accent' as string]: accent,
              opacity: i.show ? 1 : 0,
              transform: i.show ? 'none' : `translateX(${side})`,
              transitionDuration: i.show ? '.2s' : '.3s',
            }}
          >
            {fa
              ? <i className={`${i.variant.icon} mt-[0.1rem] shrink-0 text-[1.2rem]`} style={{ color: 'rgb(var(--accent))' }} />
              : <span className="material-icons mt-[0.05rem] shrink-0 text-[1.4rem]" style={{ color: 'rgb(var(--accent))' }}>{i.variant.icon}</span>}
            <div className="min-w-0 flex-1">
              <div className={`text-[0.95rem] leading-[1.4] text-paper ${i.caption ? '' : 'whitespace-pre-wrap break-words'}`} dangerouslySetInnerHTML={{ __html: i.html }} />
              {i.caption && <div className="mt-0.5 text-[0.8rem] text-g3" dangerouslySetInnerHTML={{ __html: i.caption }} />}
            </div>
            {i.progress && (
              <div
                className="absolute bottom-0 left-0 h-[0.2rem] w-full origin-left opacity-50"
                style={{ background: 'rgb(var(--accent))', animation: `uq-shrink ${i.duration}ms linear forwards` }}
              />
            )}
          </div>
        )
      })}
    </div>
  )
}

/* ------------------------------------------------------------------------------------------------ drawtext */

type TextPos = 'left' | 'right' | 'top'
interface Draw { text: string; position: TextPos; present: boolean; shown: boolean; pressed: boolean }

const normPos = (p: unknown): TextPos => (p === 'right' || p === 'top' ? p : 'left')

const SLOT: Record<TextPos, string> = {
  left: 'left-[0.6rem] top-1/2 -translate-y-1/2',
  right: 'right-[0.6rem] top-1/2 -translate-y-1/2',
  top: 'left-1/2 top-[0.6rem] -translate-x-1/2',
}
const OFFSCREEN: Record<TextPos, string> = { left: 'translateX(-8rem)', right: 'translateX(8rem)', top: 'translateY(-5rem)' }

function DrawText() {
  const [d, setD] = useState<Draw>({ text: '', position: 'left', present: false, shown: false, pressed: false })
  const timers = useRef<number[]>([])
  const later = (fn: () => void, ms: number) => { timers.current.push(window.setTimeout(fn, ms)) }
  const cancel = () => { timers.current.forEach(window.clearTimeout); timers.current = [] }
  useEffect(() => cancel, [])

  // a new event cancels the pending steps of the previous one (the old UI let a late HIDE_TEXT hide a text that was drawn right after it)
  useNuiEvent('DRAW_TEXT', (t: any) => {
    cancel()
    setD({ text: String(t?.text ?? ''), position: normPos(t?.position), present: true, shown: false, pressed: false })
    later(() => setD(s => ({ ...s, shown: true })), 100)
  })

  useNuiEvent('CHANGE_TEXT', (t: any) => {
    cancel()
    setD(s => ({ ...s, shown: false, pressed: true })) // slide out highlighted, then back in with the new text
    later(() => {
      setD(s => ({ ...s, text: String(t?.text ?? ''), position: normPos(t?.position), pressed: false, shown: false }))
      later(() => setD(s => ({ ...s, shown: s.present })), 100)
    }, 500)
  })

  useNuiEvent('HIDE_TEXT', () => {
    cancel()
    setD(s => ({ ...s, shown: false }))
    later(() => setD(s => ({ ...s, present: false, pressed: false })), 1000)
  })

  useNuiEvent('KEY_PRESSED', () => setD(s => ({ ...s, pressed: true })))

  if (!d.present) return null
  return (
    <div id="drawtext" className={`pointer-events-none fixed z-40 ${SLOT[d.position]}`}>
      <div
        className={`rounded-uq border px-3 py-2 text-[0.95rem] transition-[opacity,transform,background-color] duration-500 ${d.pressed ? 'border-brand bg-brand text-on' : 'border-g5 bg-g7/95 text-paper'}`}
        style={{ opacity: d.shown ? 1 : 0, transform: d.shown ? 'none' : OFFSCREEN[d.position] }}
        dangerouslySetInnerHTML={{ __html: d.text }}
      />
    </div>
  )
}

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  return (
    <>
      <Notifications />
      <DrawText />
    </>
  )
}
