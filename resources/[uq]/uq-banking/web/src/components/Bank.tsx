import { useState } from 'react'
import { Sidebar } from './Sidebar'
import { Money } from './Money'
import { Transfer } from './Transfer'
import { Options } from './Options'
import { Center, fmtDate, money } from './ui'
import type { BankCtx } from './types'

type View = 'home' | 'money' | 'transfer' | 'options'
const TABS: Array<[View, string]> = [['home', 'Home'], ['money', 'Money'], ['transfer', 'Transfer'], ['options', 'Account options']]

export function Bank({ ctx, onClose }: { ctx: BankCtx; onClose: () => void }) {
  const [view, setView] = useState<View>('home')
  const [selected, setSelected] = useState('checking')
  const rows = ctx.statements[selected] ?? []

  return (
    <Center>
    <div
      className="flex h-[40rem] w-[68rem] max-w-[96vw] overflow-hidden rounded-uq border border-g5 bg-g7/95"
      style={{ animation: 'uq-rise .2s ease-out both' }}
    >
      <Sidebar name={ctx.name} cash={ctx.cash} cid={ctx.cid} accounts={ctx.accounts} selected={selected} onSelect={setSelected} onClose={onClose} />

      <main className="flex min-w-0 flex-1 flex-col">
        <nav className="flex gap-1 border-b border-g5 px-4 pt-3">
          {TABS.map(([id, label]) => (
            <button
              key={id}
              type="button"
              onClick={() => setView(id)}
              className={`display h-9 rounded-t-uq px-4 text-[1rem] tracking-[0.06em] ${
                view === id ? 'border-b-2 border-brand text-paper' : 'border-b-2 border-transparent text-g3 hover:text-g1'
              }`}
            >
              {label}
            </button>
          ))}
        </nav>

        <div className="uq-scroll min-h-0 flex-1 overflow-y-auto p-5">
          {view === 'home' && (
            <div>
              <div className="lbl mb-3">Statement — {selected}</div>
              {rows.length === 0 ? (
                <div className="py-10 text-center text-[0.9rem] text-g3">No transactions yet</div>
              ) : (
                <ul className="flex flex-col gap-1.5">
                  {[...rows].reverse().map((s, i) => (
                    <li key={s.id ?? `${s.date}-${i}`} className="grid grid-cols-[6rem_1fr_1.4fr_auto] items-center gap-3 rounded-uq border border-g5 bg-g6 px-3 py-2 text-[0.85rem]">
                      <span className="text-g3">{fmtDate(s.date)}</span>
                      <span className="truncate text-g2">{s.user}</span>
                      <span className="truncate text-g2">{s.reason}</span>
                      <span className={s.type === 'deposit' ? 'text-brand' : 'text-err'}>
                        {s.type === 'deposit' ? '+' : '-'}{money(s.amount)}
                      </span>
                    </li>
                  ))}
                </ul>
              )}
            </div>
          )}
          {view === 'money' && <Money ctx={ctx} />}
          {view === 'transfer' && <Transfer ctx={ctx} />}
          {view === 'options' && <Options ctx={ctx} />}
        </div>
      </main>
    </div>
    </Center>
  )
}
