import { useCallback, useState } from 'react'
import { debugData, fetchNui, useEscClose, useNuiMessage } from '@uq/kit'

/*
 * Lua contract (client.lua) - unchanged:
 *   VehicleList { garageLabel, vehicles[] }   open the garage list (NUI focus is given by Lua)
 * NUI callbacks: closeGarage, takeOutVehicle { vehicle, garage, index, plate, type, depotPrice, stats },
 *                takeOutDepo (same payload), trackVehicle (the plate as a JSON string).
 */

interface Vehicle {
  vehicle: string
  vehicleLabel: string
  plate: string
  state: number
  fuel: number
  engine: number
  body: number
  distance: number
  garage: unknown
  type: string
  index: string | number
  depotPrice: number
  balance: number
}

debugData([
  {
    action: 'VehicleList', delay: 400, garageLabel: 'Legion Square',
    vehicles: [
      { vehicle: 'sultan', vehicleLabel: 'Sultan RS', plate: 'UQ 4821', state: 1, fuel: 82, engine: 940, body: 880, distance: 12450, type: 'public', index: 'legion', depotPrice: 0, balance: 0 },
      { vehicle: 'bati', vehicleLabel: 'Bati 801', plate: 'UQ 1093', state: 0, fuel: 45, engine: 600, body: 700, distance: 3210, type: 'public', index: 'legion', depotPrice: 0, balance: 4200 },
      { vehicle: 'kuruma', vehicleLabel: 'Kuruma', plate: 'UQ 7712', state: 1, fuel: 18, engine: 400, body: 300, distance: 90210, type: 'depot', index: 'legion', depotPrice: 250, balance: 0 },
    ],
  },
])

const pct = (v: number, max: number) => Math.min(Math.max(((Number(v) || 0) / max) * 100, 0), 100)

/** The label of the action button, same rules as the old UI. */
function status(v: Vehicle) {
  const priced = v.depotPrice > 0
  if (v.state === 0) {
    if (!priced) return 'Out'
    return v.type === 'public' ? 'Depot' : v.type === 'depot' ? `$${v.depotPrice.toFixed(0)}` : 'Out'
  }
  if (v.state === 1) {
    if (!priced) return 'Drive'
    return v.type === 'depot' ? `$${v.depotPrice.toFixed(0)}` : v.type === 'public' ? 'Depot' : 'Drive'
  }
  return 'Impound'
}

function Stat({ label, value, max }: { label: string; value: number; max: number }) {
  const p = pct(value, max)
  const color = p >= 75 ? 'bg-brand' : p >= 50 ? 'bg-[#ffb020]' : 'bg-err'
  return (
    <div>
      <div className="flex justify-between text-[0.7rem] uppercase tracking-[0.1em] text-g3">
        <span>{label}</span>
        <span className="text-g2">{Math.round(p)}%</span>
      </div>
      <div className="mt-1 h-1.5 overflow-hidden rounded-full bg-g6">
        <div className={`h-full rounded-full ${color}`} style={{ width: `${p}%` }} />
      </div>
    </div>
  )
}

export function Garage() {
  const [label, setLabel] = useState('')
  const [vehicles, setVehicles] = useState<Vehicle[] | null>(null)

  useNuiMessage('VehicleList', (m: any) => {
    setLabel(m.garageLabel ?? '')
    setVehicles(Array.isArray(m.vehicles) ? m.vehicles : Object.values(m.vehicles ?? {}))
  })

  const close = useCallback(() => { setVehicles(null); fetchNui('closeGarage') }, [])
  useEscClose(close, !!vehicles)

  if (!vehicles) return null

  const act = (v: Vehicle, s: string) => {
    if (s === 'Depot' || s === 'Impound') return
    if (s === 'Out') {
      fetchNui('trackVehicle', v.plate)
    } else {
      const data = {
        vehicle: v.vehicle, garage: v.garage, index: v.index, plate: v.plate, type: v.type, depotPrice: v.depotPrice,
        stats: { fuel: v.fuel, engine: v.engine, body: v.body },
      }
      fetchNui(v.depotPrice > 0 ? 'takeOutDepo' : 'takeOutVehicle', data)
    }
    close()
  }

  return (
    <div className="fixed right-[6vw] top-[8vh] w-[30rem] overflow-hidden rounded-uq border border-g5 bg-g7/95" style={{ animation: 'uq-rise .2s ease-out both' }}>
      <div className="flex items-center justify-between border-b border-g5 border-l-[3px] border-l-brand px-5 py-4">
        <div className="display text-[1.5rem] text-paper">{label}</div>
        <button type="button" onClick={close} className="text-g3 hover:text-paper" aria-label="Close">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round"><path d="M6 6l12 12M18 6L6 18" /></svg>
        </button>
      </div>

      <div className="uq-scroll flex max-h-[76vh] flex-col gap-3 overflow-y-auto p-4">
        {vehicles.map((v, i) => {
          const s = status(v)
          const locked = s === 'Depot' || s === 'Impound'
          const muted = locked || s === 'Out'
          return (
            <div key={`${v.plate}-${i}`} className="rounded-uq border border-g5 bg-g6 p-4">
              <div className="flex items-start justify-between gap-3">
                <div className="min-w-0">
                  <div className="display truncate text-[1.25rem] text-paper">{v.vehicleLabel}</div>
                  <div className="mt-1.5 flex items-center gap-2 text-[0.8rem] text-g3">
                    <span className="rounded-uq border border-g4 px-1.5 py-0.5 text-g2">{v.plate}</span>
                    <span>{v.distance}mi</span>
                  </div>
                </div>
                <div className="flex shrink-0 flex-col items-end gap-2">
                  <span className="text-[0.75rem] text-g3">{v.balance > 0 ? `Balance: $${v.balance.toFixed(0)}` : 'Paid Off'}</span>
                  <button
                    type="button"
                    disabled={locked}
                    onClick={() => act(v, s)}
                    className={`display h-8 min-w-[5.5rem] rounded-uq px-4 text-[0.95rem] tracking-[0.06em] ${
                      locked ? 'cursor-not-allowed bg-g7 text-g3 opacity-60' : muted ? 'bg-g7 text-paper hover:bg-g5' : 'bg-brand text-on hover:bg-brand2'
                    }`}
                  >
                    {s}
                  </button>
                </div>
              </div>

              <div className="mt-4 grid grid-cols-3 gap-4">
                <Stat label="Fuel" value={v.fuel} max={100} />
                <Stat label="Engine" value={v.engine} max={1000} />
                <Stat label="Body" value={v.body} max={1000} />
              </div>
            </div>
          )
        })}
      </div>
    </div>
  )
}
