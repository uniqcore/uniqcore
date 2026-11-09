import { useEffect, useState } from 'react'
import { debugData, fetchNui, useNuiMessage, useTheme } from '@uq/kit'

/*
 * Lua contract (client.lua)
 *   open                      show the key fob (Lua gives NUI focus)
 * NUI callbacks: unlock, lock, trunk, engine (each closes the fob) and closui (Escape).
 */

debugData([{ action: 'open', delay: 400 }])

const Icon = ({ d }: { d: string }) => (
  <svg viewBox="0 0 24 24" className="h-7 w-7" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round">
    <path d={d} />
  </svg>
)

const ACTIONS = [
  { event: 'unlock', label: 'Unlock', icon: 'M7 11V8a5 5 0 0 1 9.5-2M5 11h14v10H5z' },
  { event: 'lock', label: 'Lock', icon: 'M7 11V8a5 5 0 0 1 10 0v3M5 11h14v10H5z' },
  { event: 'trunk', label: 'Trunk', icon: 'M3 15l2-6h14l2 6M3 15v4h18v-4M3 15h18M8 12h8' },
  { event: 'engine', label: 'Engine', icon: 'M12 3v8M7 6.5a7 7 0 1 0 10 0' },
]

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  const [open, setOpen] = useState(false)

  useNuiMessage('open', () => setOpen(true))

  const press = (event: string) => {
    setOpen(false)
    fetchNui(event)
  }

  useEffect(() => {
    if (!open) return
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') { setOpen(false); fetchNui('closui') }
    }
    window.addEventListener('keyup', onKey)
    return () => window.removeEventListener('keyup', onKey)
  }, [open])

  if (!open) return null

  return (
    <div className="fixed inset-0">
      <div
        className="absolute bottom-[5vh] right-[5vh] w-[20rem] rounded-uq border border-g5 bg-g7/95 p-4"
        style={{ animation: 'uq-rise .2s ease-out both' }}
      >
        <div className="display mb-3 text-[1.5rem]">Vehicle keys</div>
        <div className="grid grid-cols-2 gap-2">
          {ACTIONS.map((a) => (
            <button
              key={a.event}
              onClick={() => press(a.event)}
              className="flex flex-col items-center gap-2 rounded-uq bg-g6 px-4 py-5 text-paper transition-colors hover:bg-brand hover:text-on"
            >
              <Icon d={a.icon} />
              <span className="lbl">{a.label}</span>
            </button>
          ))}
        </div>
        <div className="lbl mt-3 text-center text-g3">Esc to close</div>
      </div>
    </div>
  )
}
