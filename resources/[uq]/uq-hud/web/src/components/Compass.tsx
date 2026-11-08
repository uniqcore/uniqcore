import { useMemo, useState } from 'react'
import { useNuiMessage } from '@uq/kit'

const NAMES = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW']
const SPAN = 180 // degrees visible at once

interface Plate {
  show: boolean
  street1: string
  street2: string
  showCompass: boolean
  showStreets: boolean
  showPointer: boolean
  showDegrees: boolean
}
const EMPTY: Plate = { show: false, street1: '', street2: '', showCompass: false, showStreets: false, showPointer: false, showDegrees: false }

export function Compass() {
  const [plate, setPlate] = useState<Plate>(EMPTY)
  const [heading, setHeading] = useState(0)

  // Not merged on purpose: on foot Lua only sends { show, showCompass }, which hides streets/pointer/degrees
  useNuiMessage('baseplate', m => setPlate({
    show: m.show === true,
    street1: m.street1 ?? '',
    street2: m.street2 ?? '',
    showCompass: m.showCompass === true,
    showStreets: m.showStreets === true,
    showPointer: m.showPointer === true,
    showDegrees: m.showDegrees === true,
  }))

  useNuiMessage('update', m => {
    const v = Number(m.value)
    if (Number.isFinite(v)) setHeading(v)
  })

  // ticks every 15 degrees from -90 to 450 so the strip wraps without a seam
  const ticks = useMemo(() => {
    const out: { deg: number; label?: string; major: boolean }[] = []
    for (let deg = -90; deg <= 450; deg += 15) {
      const norm = ((deg % 360) + 360) % 360
      out.push({ deg, major: norm % 45 === 0, label: norm % 45 === 0 ? NAMES[norm / 45] : undefined })
    }
    return out
  }, [])

  return (
    <div id="hud-compass" className={`fixed left-1/2 top-[0.8rem] w-[21rem] -translate-x-1/2 transition-opacity duration-300 ${plate.show ? 'opacity-100' : 'opacity-0'}`}>
      {plate.showStreets && (
        <div className="relative mb-[0.2rem] h-[1.2rem] text-[0.95rem] font-semibold text-paper [text-shadow:0_0_0.2rem_rgba(0,0,0,0.9)]">
          <div className="absolute right-[53%] truncate text-right">{plate.street1}</div>
          <div className="absolute left-[53%] truncate text-left text-g2">{plate.street2}</div>
        </div>
      )}

      {plate.showCompass && (
        <div className="relative pt-[0.55rem]">
          {plate.showPointer && (
            <div className="absolute top-0 left-1/2 h-0 w-0 -translate-x-1/2 border-x-[0.4rem] border-t-[0.5rem] border-x-transparent border-t-brand" />
          )}
          <svg viewBox={`${heading - SPAN / 2} 0 ${SPAN} 22`} className="block h-[2.7rem] w-full"
            style={{ WebkitMaskImage: 'linear-gradient(90deg, transparent, #000 22%, #000 78%, transparent)', maskImage: 'linear-gradient(90deg, transparent, #000 22%, #000 78%, transparent)' }}>
            {ticks.map(t => {
              const north = t.label === 'N'
              return (
                <g key={t.deg}>
                  <rect x={t.deg - (t.major ? 0.7 : 0.4)} y={t.major ? 12 : 15} width={t.major ? 1.4 : 0.8} height={t.major ? 8 : 5}
                    fill={north ? 'rgb(var(--brand))' : '#fff'} opacity={t.major ? 1 : 0.55} />
                  {t.label && (
                    <text x={t.deg} y={9} textAnchor="middle" fontSize={t.label.length === 1 ? 9 : 6.5} fontWeight={700}
                      fill={north ? 'rgb(var(--brand))' : '#fff'} style={{ fontFamily: 'var(--font-display)' }}>{t.label}</text>
                  )}
                </g>
              )
            })}
          </svg>
          {plate.showDegrees && (
            <div className="mt-[0.1rem] text-center text-[0.8rem] font-semibold tabular-nums text-g2 [text-shadow:0_0_0.2rem_rgba(0,0,0,0.9)]">{Math.round(heading)}°</div>
          )}
        </div>
      )}
    </div>
  )
}
