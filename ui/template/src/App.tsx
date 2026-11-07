import { useState } from 'react'
import { debugData, fetchNui, useEscClose, useNuiEvent, useTheme } from '@uq/kit'

debugData([{ action: 'open', data: {} }]) // browser preview only

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  const [open, setOpen] = useState(false)
  const close = () => { setOpen(false); fetchNui('close') }

  useNuiEvent('open', () => setOpen(true))
  useNuiEvent('close', () => setOpen(false))
  useEscClose(close, open)

  if (!open) return null
  return (
    <div className="fixed left-1/2 top-1/2 w-[28rem] -translate-x-1/2 -translate-y-1/2 rounded-uq border border-g5 bg-g7/95 p-5">
      <div className="display text-[1.5rem]">Your script</div>
      <p className="mt-2 text-[0.9rem] text-g2">Replace me. Use bg-brand, text-brand, rounded-uq, font-display.</p>
      <button onClick={close} className="display mt-4 h-10 rounded-uq bg-brand px-5 text-[1.05rem] tracking-[0.06em] text-on hover:bg-brand2">Close</button>
    </div>
  )
}
