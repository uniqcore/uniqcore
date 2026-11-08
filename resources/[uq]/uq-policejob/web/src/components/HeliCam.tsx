import { useState } from 'react'
import type { CSSProperties } from 'react'
import { useNuiType } from '@uq/kit'

interface VehicleInfo { model: string; plate: string; speed: number | string; street: string }

const outline: CSSProperties = { textShadow: '-1px -1px 0 #000, 1px -1px 0 #000, -1px 1px 0 #000, 1px 1px 0 #000' }

// Lua (client/heli.lua): heliopen / heliclose / heliscan / heliupdateinfo / disablescan
export function HeliCam() {
  const [open, setOpen] = useState(false)
  const [scan, setScan] = useState(0)
  const [info, setInfo] = useState<VehicleInfo | null>(null)

  useNuiType('heliopen', () => { setOpen(true); setScan(0) })
  useNuiType('heliclose', () => { setOpen(false); setInfo(null); setScan(0) })
  useNuiType<{ type: string; scanvalue: number }>('heliscan', (m) => setScan(m.scanvalue))
  useNuiType<VehicleInfo & { type: string }>('heliupdateinfo', (m) => {
    setInfo({ model: m.model, plate: m.plate, speed: m.speed, street: m.street })
    setScan(100)
  })
  useNuiType('disablescan', () => { setInfo(null); setScan(0) })

  if (!open) return null

  return (
    <div data-ui="heli" className="fixed inset-0 font-mono uppercase text-white" style={outline}>
      {info && (
        <>
          <div className="absolute left-1/2 top-[35%] -translate-x-1/2 -translate-y-1/2">MODEL: {info.model}</div>
          <div className="absolute left-[70%] top-[50.7%] -translate-x-1/2 -translate-y-1/2">{info.street}</div>
          <div className="absolute bottom-[30%] left-1/2 -translate-x-1/2 -translate-y-1/2">PLATE: {info.plate}</div>
          <div className="absolute left-[35%] top-[35%] text-[1.375rem]">{info.speed} KM/U</div>
          <div className="absolute left-1/2 top-1/2 h-[4.375rem] w-[4.375rem] -translate-x-1/2 -translate-y-1/2 border border-[#ab0c0c]" />
        </>
      )}
      <div className="absolute bottom-[39%] left-[37%] h-[20vh] w-[1vw] border-2 border-[#ccc]">
        <div className="bg-[#ccc]" style={{ height: `${scan}%` }} />
      </div>
    </div>
  )
}
