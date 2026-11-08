import { useState } from 'react'
import { debugData, useNuiMessage, useTheme } from '@uq/kit'

/*
 * Lua contract (client.lua) - unchanged, fields are sent next to `action`:
 *   Update { type = 'creator', active, data = { RaceName, Checkpoints, TireDistance }, racedata = { ClosestCheckpoint } }
 *   Update { type = 'race',    active, data = { RaceName, CurrentCheckpoint, TotalCheckpoints, CurrentLap, TotalLaps,
 *                                              Time, BestLap, TotalTime } }
 * Creator messages come every 200 ms, race messages every 12 ms. The creator panel is hidden while a race is shown.
 */

interface Creator { name: string; checkpoints: number; tire: number | string; closest: number }
interface Race { name: string; checkpoint: number; checkpoints: number; lap: number; laps: number; time: number; best: number; total: number }

debugData([
  { action: 'Update', delay: 300, type: 'creator', active: true, data: { RaceName: 'Vinewood Sprint', Checkpoints: [1, 2, 3, 4], TireDistance: 9 }, racedata: { ClosestCheckpoint: 3 } },
])

// same format as the old UI: h:mm:ss
const hms = (value: number) => {
  let s = Number(value) || 0
  const h = Math.floor(s / 3600); s -= h * 3600
  const m = Math.floor(s / 60); s -= m * 60
  return `${h}:${m < 10 ? '0' + m : m}:${s < 10 ? '0' + s : s}`
}

const GOOD = 'rgb(34 211 107)'
const BAD = 'rgb(var(--err))'

function Key({ k, color }: { k: string; color?: string }) {
  return (
    <span
      className="display inline-flex h-[1.5rem] min-w-[1.5rem] items-center justify-center rounded-uq border border-g5 bg-g6 px-1.5 text-[0.95rem] leading-none"
      style={{ color }}
    >{k}</span>
  )
}

function Hint({ keys, children }: { keys: React.ReactNode; children: React.ReactNode }) {
  return (
    <div className="flex items-center gap-2 text-[0.9rem] text-g2">
      <span className="flex items-center gap-1">{keys}</span>
      <span>{children}</span>
    </div>
  )
}

function Stat({ label, value, strong }: { label: string; value: React.ReactNode; strong?: boolean }) {
  return (
    <div className="flex items-baseline justify-between gap-4 border-b border-g5 py-1.5 last:border-0">
      <span className="lbl">{label}</span>
      <span className={`display tabular-nums ${strong ? 'text-[1.35rem] text-brand' : 'text-[1.1rem] text-paper'}`}>{value}</span>
    </div>
  )
}

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  const [creator, setCreator] = useState<Creator | null>(null)
  const [race, setRace] = useState<Race | null>(null)

  useNuiMessage('Update', (m: any) => {
    const d = m.data ?? {}
    if (m.type === 'creator') {
      if (!m.active) return setCreator(null)
      setCreator({
        name: String(d.RaceName ?? ''),
        checkpoints: Array.isArray(d.Checkpoints) ? d.Checkpoints.length : Object.keys(d.Checkpoints ?? {}).length,
        tire: d.TireDistance ?? 0,
        closest: Number(m.racedata?.ClosestCheckpoint) || 0,
      })
    } else if (m.type === 'race') {
      if (!m.active) return setRace(null)
      setRace({
        name: String(d.RaceName ?? ''),
        checkpoint: Number(d.CurrentCheckpoint) || 0,
        checkpoints: Number(d.TotalCheckpoints) || 0,
        lap: Number(d.CurrentLap) || 0,
        laps: Number(d.TotalLaps) || 0,
        time: d.Time,
        best: Number(d.BestLap) || 0,
        total: d.TotalTime,
      })
    }
  })

  const panel = 'fixed bottom-[23vh] left-[2.7vh] w-[19rem] overflow-hidden rounded-uq border border-g5 border-l-[3px] border-l-brand bg-g7/95'
  const anim = { animation: 'uq-rise .2s ease-out both' }

  if (race) {
    return (
      <div className={panel} style={anim}>
        <div className="border-b border-g5 px-4 py-2.5">
          <div className="lbl">Race</div>
          <div className="display text-[1.3rem] leading-tight text-paper">{race.name}</div>
        </div>
        <div className="px-4 py-1">
          <Stat label="Checkpoint" value={`${race.checkpoint} / ${race.checkpoints}`} />
          <Stat label="Round" value={race.laps === 0 ? 'Sprint' : `${race.lap} / ${race.laps}`} />
          <Stat label="Round time" value={hms(race.time)} strong />
          <Stat label="Best round" value={race.best !== 0 ? hms(race.best) : 'N/A'} />
          <Stat label="Total time" value={hms(race.total)} />
        </div>
      </div>
    )
  }

  if (creator) {
    return (
      <div className={panel} style={anim}>
        <div className="border-b border-g5 px-4 py-2.5">
          <div className="lbl">Race editor</div>
          <div className="display text-[1.3rem] leading-tight text-paper">{creator.name}</div>
        </div>
        <div className="px-4 pt-1">
          <Stat label="Checkpoints" value={`${creator.checkpoints} / ?`} />
        </div>
        <div className="flex flex-col gap-1.5 px-4 pb-3 pt-2">
          <Hint keys={<Key k="7" color={GOOD} />}>Add Checkpoint</Hint>
          <Hint keys={<><Key k="+ ]" color={GOOD} /><Key k="- [" color={BAD} /></>}>Tire Distance [{creator.tire}.0]</Hint>
          {creator.closest !== 0 && <Hint keys={<Key k="8" color={BAD} />}>Delete Checkpoint [{creator.closest}]</Hint>}
          <Hint keys={<Key k="9" color={BAD} />}>Cancel Editor</Hint>
          <Hint keys={<Key k="K" color={GOOD} />}>Save Race</Hint>
        </div>
      </div>
    )
  }

  return null
}
