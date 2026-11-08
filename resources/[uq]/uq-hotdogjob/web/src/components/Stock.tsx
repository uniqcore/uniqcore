import { useState } from 'react'
import { useNuiMessage } from '@uq/kit'
import hotdog from '../assets/hotdog.png'

interface StockEntry { Current: number; Max: number[] }
interface UpdateMessage {
  action: string
  IsActive: boolean
  Stock: Record<string, StockEntry>
  Level: { lvl: number; rep?: number }
}

// same order and ratings as the old UI: exotic = A, rare = B, common = C
const ROWS = [
  { key: 'exotic', rating: 'A', color: 'text-[#4ade80]' },
  { key: 'rare', rating: 'B', color: 'text-[#fb923c]' },
  { key: 'common', rating: 'C', color: 'text-[#f87171]' },
]

export function Stock() {
  const [data, setData] = useState<UpdateMessage | null>(null)
  const [visible, setVisible] = useState(false)

  // Lua: SendNUIMessage({ action = 'UpdateUI', IsActive = ..., Stock = ..., Level = ... }) every second while active
  useNuiMessage<UpdateMessage>('UpdateUI', (msg) => {
    if (msg.IsActive) setData(msg) // keep the last data so the panel can fade out with it
    setVisible(!!msg.IsActive)
  })

  if (!data) return null
  const { lvl, rep } = data.Level

  return (
    <div
      className="pointer-events-none fixed right-[5vh] top-[15.5vh] w-[11.5rem] rounded-uq border border-g5 bg-g7/90 p-3 transition-opacity duration-300"
      style={{ opacity: visible ? 1 : 0 }}
    >
      <div className="flex items-baseline justify-between">
        <div className="display text-[1.25rem] text-brand">Stock</div>
        <div className="lbl normal-case tracking-[0.08em]">Level {lvl} : {rep ?? 0}xp</div>
      </div>

      <div className="mt-2 space-y-1.5">
        {ROWS.map(({ key, rating, color }) => {
          const stock = data.Stock[key]
          if (!stock) return null
          return (
            <div key={key} className="flex h-[2.1rem] items-center gap-2 rounded-uq border border-g5 bg-g6 px-2">
              <img src={hotdog} alt="" className="h-[1.5rem] w-[1.5rem] object-contain" />
              <span className={`display text-[1.1rem] ${color}`}>{rating}</span>
              <span className="ml-auto text-[0.8rem] tabular-nums text-paper">
                {stock.Current} / {stock.Max[lvl - 1] ?? '?'}
              </span>
            </div>
          )
        })}
      </div>
    </div>
  )
}
