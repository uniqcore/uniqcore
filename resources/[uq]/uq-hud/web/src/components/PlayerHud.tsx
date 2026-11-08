import { useState } from 'react'
import { useNuiMessage } from '@uq/kit'
import { Ring } from './Ring'

const C = {
  health: '#3FA554', dead: '#ff2d2d', armor: '#326dbf', low: '#ff2d2d', hunger: '#dd6e14', thirst: '#1a7cad',
  stress: '#ff2d2d', oxygen: '#8aa8bd', pink: '#ff4885', purple: '#b648ff', white: '#ffffff', yellow: '#ffff3e',
  radio: '#d64763',
}

type Tick = Record<string, any>
const num = (v: unknown) => (typeof v === 'number' && Number.isFinite(v) ? v : 0)

interface RingSpec { key: string; value: number; color: string; icon: string; iconColor?: string }

/** Same visibility rules as the old Vue HUD (dynamic* settings hide a stat while it is "fine") */
function build(d: Tick): RingSpec[] {
  const out: RingSpec[] = []
  const dead = d.playerDead === true

  out.push({
    key: 'voice',
    value: (num(d.voice) / 5) * 100,
    color: d.radioActive ? C.radio : d.talking ? C.yellow : C.white,
    icon: d.radio ? 'headset' : 'microphone',
    iconColor: d.radioActive ? C.radio : d.talking ? C.yellow : C.white,
  })

  if (!d.dynamicHealth || num(d.health) < 100)
    out.push({ key: 'health', value: dead ? 100 : num(d.health), color: dead ? C.dead : C.health, icon: 'heart' })

  if (!d.dynamicArmor || num(d.armor) !== 0)
    out.push({ key: 'armor', value: num(d.armor), color: num(d.armor) <= 0 ? C.low : C.armor, icon: 'shield-halved' })

  if (!d.dynamicHunger || num(d.hunger) < 100)
    out.push({ key: 'hunger', value: num(d.hunger), color: num(d.hunger) <= 30 ? C.low : C.hunger, icon: 'burger' })

  if (!d.dynamicThirst || num(d.thirst) < 100)
    out.push({ key: 'thirst', value: num(d.thirst), color: num(d.thirst) <= 30 ? C.low : C.thirst, icon: 'droplet' })

  if (!d.dynamicStress || num(d.stress) !== 0)
    out.push({ key: 'stress', value: num(d.stress), color: C.stress, icon: 'brain' })

  if (!d.dynamicOxygen || num(d.oxygen) < 100)
    out.push({ key: 'oxygen', value: num(d.oxygen), color: C.oxygen, icon: 'lungs' })

  if (d.armed === true) out.push({ key: 'armed', value: 100, color: C.pink, icon: 'bars-staggered' })

  if (num(d.parachute) >= 0 && d.parachute !== undefined)
    out.push({ key: 'parachute', value: (num(d.parachute) / 2) * 100, color: C.white, icon: 'parachute-box' })

  const engine = d.engine
  if (typeof engine === 'number' && engine >= 0 && !(d.dynamicEngine && engine >= 95)) {
    const color = engine <= 45 ? C.low : engine <= 75 ? C.hunger : C.health
    out.push({ key: 'engine', value: engine, color, icon: 'oil-can', iconColor: color })
  }

  if (d.harness === true) out.push({ key: 'harness', value: num(d.hp), color: C.purple, icon: 'user-slash' })

  if (d.cruise === true) out.push({ key: 'cruise', value: num(d.speed), color: C.pink, icon: 'gauge-high' })

  const nos = d.nos
  if (typeof nos === 'number' && nos >= 0 && !(d.dynamicNitro && nos === 0))
    out.push({ key: 'nos', value: nos, color: C.pink, icon: 'meteor', iconColor: d.nitroActive ? C.radio : C.white })

  if (d.dev === true) out.push({ key: 'dev', value: 100, color: '#9aa0a6', icon: 'terminal' })

  return out
}

export function PlayerHud() {
  const [tick, setTick] = useState<Tick>({ show: false })

  useNuiMessage('hudtick', m => {
    const { action: _a, ...fields } = m
    // partial messages (show = false / true on their own) must not wipe the last known stats
    const next: Tick = { ...fields }
    if (typeof fields.hp === 'number') next.hp = fields.hp * 5 // harness durability: 20 hits -> 0..100
    setTick(prev => ({ ...prev, ...next }))
  })

  const visible = tick.show === true && tick.isPaused !== 1
  const rings = build(tick)

  return (
    <div id="hud-player" className={`fixed bottom-[0.3rem] left-[2rem] flex items-center gap-[0.4rem] transition-opacity duration-300 ${visible ? 'opacity-100' : 'opacity-0'}`}>
      {rings.map(r => (
        <Ring key={r.key} value={r.value} color={r.color} size={2.9}>
          <i className={`fa-solid fa-${r.icon} text-[1.1rem]`} style={{ color: r.iconColor ?? '#fff' }} />
        </Ring>
      ))}
    </div>
  )
}
