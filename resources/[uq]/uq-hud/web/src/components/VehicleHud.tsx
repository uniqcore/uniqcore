import { useState } from 'react'
import { useNuiMessage } from '@uq/kit'
import { Ring } from './Ring'
import { SPEED_MAX, SPEED_UNIT } from '../lib/config'

type Car = Record<string, any>
const num = (v: unknown) => (typeof v === 'number' && Number.isFinite(v) ? v : 0)

export function VehicleHud() {
  const [car, setCar] = useState<Car>({ show: false })

  useNuiMessage('car', m => {
    const { action: _a, ...fields } = m
    // leaving the vehicle sends { show = false, seatbelt = false, cruise = false } only: keep the rest
    setCar(prev => ({ ...prev, ...fields }))
  })

  const visible = car.show === true && car.isPaused !== 1
  const fuel = num(car.fuel)
  const fuelColor = fuel <= 20 ? '#ff2d2d' : fuel <= 30 ? '#dd6e14' : '#ffffff'
  const belted = car.seatbelt === true

  return (
    <div className={`transition-opacity duration-300 ${visible ? 'opacity-100' : 'opacity-0'}`}>
      {/* frames drawn around the GTA minimap */}
      {car.showSquareB === true && (
        <div className="fixed bottom-[4.05rem] left-[1.7rem] h-[12.5rem] w-[19.6rem] border-[0.25rem] border-g2/70" style={{ borderRadius: 'var(--radius)' }} />
      )}
      {car.showCircleB === true && (
        <div className="fixed bottom-[4.7rem] left-[2.5rem] h-[15.5rem] w-[18.4rem] rounded-full border-[0.25rem] border-g2/70" />
      )}

      <div id="hud-vehicle" className="fixed bottom-[4.4rem] left-[22.6rem] flex items-end gap-[0.5rem]">
        <Ring value={(num(car.speed) / SPEED_MAX) * 100} color="#ffffff" size={6.2} sweep={270} thickness={3}>
          <div>
            <div className="display text-[1.9rem] tabular-nums">{Math.round(num(car.speed))}</div>
            <div className="lbl !text-[0.55rem]">{SPEED_UNIT}</div>
          </div>
        </Ring>

        <div className="flex flex-col items-center gap-[0.35rem] pb-[0.2rem]">
          <Ring value={fuel} color={fuelColor} size={3.3} sweep={270} thickness={3.4}>
            <i className="fa-solid fa-gas-pump text-[0.85rem]" style={{ color: fuelColor }} />
          </Ring>
          <div className="flex items-end gap-[0.35rem]">
            {car.showSeatbelt === true && (
              <Ring value={belted ? 100 : 0} color={belted ? '#6b7280' : '#ff5100'} size={2.7} sweep={270} thickness={3.4}>
                <i className="fa-solid fa-user-slash text-[0.8rem]" style={{ color: belted ? '#6b7280' : '#ff5100' }} />
              </Ring>
            )}
            {car.showAltitude === true && (
              <Ring value={(num(car.altitude) / 750) * 100} color="#ffffff" size={3.3} sweep={270} thickness={3.4}>
                <div>
                  <div className="display text-[0.95rem] tabular-nums">{Math.round(num(car.altitude))}</div>
                  <div className="lbl !text-[0.45rem]">ALT</div>
                </div>
              </Ring>
            )}
          </div>
        </div>
      </div>
    </div>
  )
}
