import { useEffect, useRef, useState } from 'react'
import { debugData, useTheme } from '@uq/kit'

/*
 * Lua contract (client.lua) - unchanged. Messages are tagged with `type`, fields next to it:
 *   setDoorText { enable, text, color }                       the door state banner (color = css color of the state)
 *   setText { aim, details, coords, heading, hash }           door config helper: aim = 'block'|'none', details = 'block'|'none'
 *   audio { audio = { file, volume }, distance, sfx }         plays sounds/<file>
 * No NUI callbacks, the UI never takes focus.
 */

interface Msg { type: string; [key: string]: any }

debugData([
  { type: 'setDoorText', enable: true, text: '[E] Locked', color: 'rgb(210, 55, 70)', delay: 500 },
])

/** local hook: the shared kit has none for `type` tagged messages */
function useType(type: string, handler: (m: Msg) => void) {
  const saved = useRef(handler)
  useEffect(() => { saved.current = handler }, [handler])
  useEffect(() => {
    const listener = (e: MessageEvent<Msg>) => { if (e.data?.type === type) saved.current(e.data) }
    window.addEventListener('message', listener)
    return () => window.removeEventListener('message', listener)
  }, [type])
}

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  const [door, setDoor] = useState<{ text: string; color: string } | null>(null)
  const [shown, setShown] = useState(false)
  const [aim, setAim] = useState(false)
  const [details, setDetails] = useState<{ coords: string; heading: string; hash: string } | null>(null)
  const timer = useRef<number>()

  useEffect(() => () => window.clearTimeout(timer.current), [])

  useType('setDoorText', m => {
    window.clearTimeout(timer.current)
    if (m.enable) {
      setDoor({ text: String(m.text ?? ''), color: m.color || 'rgb(var(--brand))' })
      requestAnimationFrame(() => setShown(true))
    } else {
      setShown(false)
      timer.current = window.setTimeout(() => setDoor(null), 600)
    }
  })

  useType('setText', m => {
    if (m.aim !== undefined) setAim(m.aim === 'block')
    if (m.details !== undefined) {
      setDetails(m.details === 'block' ? { coords: String(m.coords ?? ''), heading: String(m.heading ?? ''), hash: String(m.hash ?? '') } : null)
    }
  })

  useType('audio', m => {
    const a = m.audio
    if (!a?.file) return
    let volume = (Number(a.volume) / 10) * Number(m.sfx)
    if (m.distance && m.distance !== 0) volume /= m.distance
    const sound = new Audio(`sounds/${a.file}`)
    sound.volume = Math.min(Math.max(volume || 0, 0), 1)
    sound.play().catch(() => {})
  })

  return (
    <>
      {door && (
        <div
          className="fixed left-[0.5vw] top-[45vh] flex items-center overflow-hidden rounded-uq border border-g5 bg-g7/95 py-2.5 pl-4 pr-5 transition-transform duration-500 ease-out"
          style={{ transform: shown ? 'translateX(0)' : 'translateX(-120%)', borderLeft: `4px solid ${door.color}` }}
        >
          <span className="display text-[1.15rem] tracking-[0.06em] text-paper">{door.text}</span>
        </div>
      )}

      {(aim || details) && (
        <div className="fixed left-[0.5vw] top-1/2 w-[22rem] rounded-uq border border-g5 border-l-[3px] border-l-brand bg-g7/95 p-4" style={{ animation: 'uq-rise .2s ease-out both' }}>
          {aim && (
            <p className="text-[0.9rem] leading-snug text-g1">
              Aim at your desired door.<br />Press the left mouse button to confirm the selected door.
            </p>
          )}
          {details && (
            <dl className="grid grid-cols-[8rem_1fr] gap-y-1.5 text-[0.85rem]">
              <dt className="lbl self-center">Coordinates</dt><dd className="truncate text-paper">{details.coords}</dd>
              <dt className="lbl self-center">Heading</dt><dd className="truncate text-paper">{details.heading}</dd>
              <dt className="lbl self-center">Hash</dt><dd className="truncate text-paper">{details.hash}</dd>
            </dl>
          )}
        </div>
      )}
    </>
  )
}
