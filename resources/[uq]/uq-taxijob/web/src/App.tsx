import { useRef, useState } from 'react'
import { debugData, fetchNui, useNuiMessage, useTheme } from '@uq/kit'

/*
 * Lua contract (client.lua) - unchanged, fields are sent next to `action`. The meter is a HUD: Lua gives no NUI focus.
 *   openMeter { toggle, meterData }    show (meterData = Config.Meter, defaultPrice is the price per mile) / hide
 *   toggleMeter                        flip started / stopped (Lua does it from the /enablemeter event and when a passenger is picked up)
 *   updateMeter { meterData }          currentFare, distanceTraveled (miles)
 *   resetMeter                         back to zero
 * NUI callback: enableMeter { enabled } on every toggle. The started / stopped state survives hiding the meter, like before.
 */

debugData([
  { action: 'openMeter', toggle: true, meterData: { defaultPrice: 2.5 }, delay: 400 },
  { action: 'toggleMeter', delay: 800 },
  { action: 'updateMeter', meterData: { currentFare: 18, distanceTraveled: 3.4 }, delay: 1200 },
])

const money = (n: unknown) => `$ ${(Number(n) || 0).toFixed(2)}`

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  const [open, setOpen] = useState(false)
  const [started, setStarted] = useState(false)
  const [perMile, setPerMile] = useState(0)
  const [fare, setFare] = useState(0)
  const [miles, setMiles] = useState(0)
  const startedRef = useRef(false)

  useNuiMessage('openMeter', (m: any) => {
    if (m.toggle) {
      setPerMile(Number(m.meterData?.defaultPrice) || 0)
      setOpen(true)
    } else setOpen(false)
  })

  useNuiMessage('toggleMeter', () => {
    const next = !startedRef.current
    startedRef.current = next
    setStarted(next)
    fetchNui('enableMeter', { enabled: next })
  })

  useNuiMessage('updateMeter', (m: any) => {
    setFare(Number(m.meterData?.currentFare) || 0)
    setMiles(Number(m.meterData?.distanceTraveled) || 0)
  })

  useNuiMessage('resetMeter', () => { setFare(0); setMiles(0) })

  if (!open) return null

  return (
    <div className="pointer-events-none fixed inset-0">
      <div
        className="absolute bottom-[5vh] right-[5vh] w-[24rem] rounded-uq border border-g5 bg-g7/95 p-4"
        style={{ animation: 'uq-rise .2s ease-out both' }}
      >
        <div className="flex items-center justify-between">
          <div className="display text-[1.5rem]">Taxi meter</div>
          <div className={`flex items-center gap-2 rounded-full border px-3 py-1 text-[0.75rem] font-semibold uppercase tracking-[0.14em] ${started ? 'border-brand/50 text-brand' : 'border-err/50 text-err'}`}>
            <span className={`h-2 w-2 rounded-full ${started ? 'bg-brand' : 'bg-err'}`} />
            {started ? 'Started' : 'Stopped'}
          </div>
        </div>

        <div className="mt-3 rounded-uq bg-g6 px-4 py-3">
          <div className="lbl">Total price</div>
          <div className="display mt-1 text-[3rem] leading-none text-brand">{money(fare)}</div>
        </div>

        <div className="mt-2 grid grid-cols-2 gap-2">
          <div className="rounded-uq bg-g6 px-4 py-3">
            <div className="lbl">Price / mile</div>
            <div className="display mt-1 text-[1.8rem] leading-none text-brand2">{money(perMile)}</div>
          </div>
          <div className="rounded-uq bg-g6 px-4 py-3">
            <div className="lbl">Distance</div>
            <div className="display mt-1 text-[1.8rem] leading-none text-paper">{miles.toFixed(2)} <span className="text-[1rem] text-g3">mi</span></div>
          </div>
        </div>
      </div>
    </div>
  )
}
