import { useState } from 'react'
import { debugData, useNuiMessage } from '@uq/kit'

/*
 * Lua contract (client.lua) - unchanged, fields are sent next to `action`:
 *   open   { players, maxPlayers, currentCops, requiredCops = { [key] = { minimumPolice, busy, label } } }   show / refresh
 *   close                                                                                                       hide
 *   setup  { items = { [key] = label } }                                                                         sent once at start (labels)
 * The labels also come with every `open`, so the panel does not depend on `setup` having arrived.
 */

interface Activity { minimumPolice: number; busy: boolean; label?: string }
interface OpenMsg { action: 'open'; players: number; maxPlayers: number; currentCops: number; requiredCops: Record<string, Activity> }

debugData([
  {
    action: 'setup', delay: 200,
    items: { storerobbery: 'Store Robbery', bankrobbery: 'Bank Robbery', jewellery: 'Jewelery', pacific: 'Pacific Bank', paleto: 'Paleto Bay Bank' },
  },
  {
    action: 'open', delay: 500, players: 23, maxPlayers: 48, currentCops: 3,
    requiredCops: {
      storerobbery: { minimumPolice: 1, busy: false, label: 'Store Robbery' },
      bankrobbery: { minimumPolice: 3, busy: true, label: 'Bank Robbery' },
      jewellery: { minimumPolice: 2, busy: false, label: 'Jewelery' },
      pacific: { minimumPolice: 5, busy: false, label: 'Pacific Bank' },
      paleto: { minimumPolice: 4, busy: false, label: 'Paleto Bay Bank' },
    },
  },
])

const GREEN = 'rgb(34 211 107)'
const AMBER = 'rgb(245 158 11)'

export function Scoreboard() {
  const [data, setData] = useState<OpenMsg | null>(null)
  const [labels, setLabels] = useState<Record<string, string>>({})

  useNuiMessage<OpenMsg>('open', m => setData(m))
  useNuiMessage('close', () => setData(null))
  useNuiMessage<{ action: string; items: Record<string, string> }>('setup', m => setLabels(m.items ?? {}))

  if (!data) return null

  const rows = Object.entries(data.requiredCops ?? {})
    .map(([key, a]) => ({ key, label: a.label ?? labels[key] ?? key, min: a.minimumPolice, busy: a.busy }))
    .sort((a, b) => a.min - b.min || a.label.localeCompare(b.label))

  return (
    <div
      className="fixed right-[2.5vw] top-1/2 w-[19rem] -translate-y-1/2 rounded-uq border border-g5 bg-g7/95"
      style={{ animation: 'uq-rise .2s ease-out both' }}
    >
      <div className="border-b border-g5 border-l-[3px] border-l-brand px-4 py-3">
        <div className="display text-[1.35rem] text-paper">Server info</div>
      </div>

      <ul>
        {rows.map(r => {
          const ready = data.currentCops >= r.min
          const status = r.busy ? { text: 'Busy', color: AMBER } : ready ? { text: 'Available', color: GREEN } : { text: `${r.min} police`, color: 'rgb(var(--err))' }
          return (
            <li key={r.key} className="flex items-center justify-between gap-3 border-b border-g6 px-4 py-2.5 last:border-b-0">
              <span className="truncate text-[0.95rem] font-semibold text-paper">{r.label}</span>
              <span className="flex shrink-0 items-center gap-2">
                <span className="h-2 w-2 rounded-full" style={{ background: status.color }} />
                <span className="lbl tabular-nums" style={{ color: status.color }}>{status.text}</span>
              </span>
            </li>
          )
        })}
      </ul>

      <div className="flex items-center justify-between border-t border-g5 px-4 py-3">
        <span className="lbl">Police on duty</span>
        <span className="display tabular-nums text-[1.2rem] text-paper">{data.currentCops}</span>
      </div>
      <div className="flex items-center justify-between border-t border-g6 px-4 py-3">
        <span className="lbl">Total players</span>
        <span className="display tabular-nums text-[1.2rem] text-brand">{data.players} <span className="text-g3">/ {data.maxPlayers}</span></span>
      </div>
    </div>
  )
}
