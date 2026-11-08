import { useState } from 'react'
import { useNuiType } from '@uq/kit'

interface EnableCam { type: string; label: string; connected: boolean; id: number | string; time: string }

const box = 'absolute bg-black/90 p-[0.3vw] text-[1.25rem]'

// Lua (client/camera.lua): enablecam / disablecam. updatecam / updatecamtime are handled too although nothing sends them today
export function SecurityCamera() {
  const [open, setOpen] = useState(false)
  const [connected, setConnected] = useState(true)
  const [label, setLabel] = useState('')
  const [ip, setIp] = useState('')
  const [date, setDate] = useState('')
  const [time, setTime] = useState('')

  useNuiType<EnableCam>('enablecam', (m) => {
    const today = new Date()
    setOpen(true)
    setIp('145.101.0.' + m.id)
    setConnected(!!m.connected)
    if (m.connected) {
      setLabel(m.label)
      setDate(`${today.getDate()}/${today.getMonth() + 1}/${today.getFullYear()}`)
      setTime('00:' + m.time)
    } else {
      setLabel('ERROR #400: BAD REQUEST')
      setDate('ERROR')
      setTime('ERROR')
    }
  })
  useNuiType('disablecam', () => setOpen(false))
  useNuiType<{ type: string; label: string }>('updatecam', (m) => setLabel(m.label))
  useNuiType<{ type: string; time: string }>('updatecamtime', (m) => setTime('00:' + m.time))

  if (!open) return null

  return (
    <div data-ui="camera" className="fixed inset-0 font-mono">
      {/* a camera that is offline shows no picture */}
      {!connected && <div className="absolute inset-0 -z-10 bg-[#191919]" />}
      <div className={`${box} left-1/2 bottom-[10%] -translate-x-1/2 -translate-y-1/2 text-center uppercase text-white`}>{label}</div>
      <div className={`${box} left-[10%] top-[10%] text-white`}>{date}</div>
      <div className={`${box} right-[10%] top-[10%] text-white`}>{time}</div>
      <div className={`${box} right-[10%] bottom-[15%] -translate-y-1/2 text-white`}>{ip}</div>
      <div className={`${box} right-[10%] bottom-[10%] -translate-y-1/2 ${connected ? 'text-[#3cc71a]' : 'text-[#ba1e1e]'}`}>
        {connected ? 'CONNECTED' : 'CONNECTION FAILED'}
      </div>
    </div>
  )
}
