import { useCallback, useEffect, useRef, useState } from 'react'
import { useNuiMessage } from '@uq/kit'
import { CURRENCY } from '../lib/config'

const fmt = new Intl.NumberFormat('en-US', { style: 'currency', currency: CURRENCY, minimumFractionDigits: 0 })
const money = (v: number) => fmt.format(Number.isFinite(v) ? v : 0)

type Account = 'cash' | 'bank'

export function MoneyHud() {
  const [amounts, setAmounts] = useState({ cash: 0, bank: 0 })
  const [visible, setVisible] = useState({ cash: false, bank: false })
  const [change, setChange] = useState<{ amount: number; minus: boolean } | null>(null)
  const timers = useRef<Partial<Record<string, number>>>({})

  const later = useCallback((id: string, ms: number, fn: () => void) => {
    window.clearTimeout(timers.current[id])
    timers.current[id] = window.setTimeout(fn, ms)
  }, [])
  useEffect(() => () => Object.values(timers.current).forEach(t => window.clearTimeout(t)), [])

  const reveal = useCallback((acc: Account, ms: number) => {
    setVisible(v => ({ ...v, [acc]: true }))
    later(acc, ms, () => setVisible(v => ({ ...v, [acc]: false })))
  }, [later])

  // balance flashes after money changes: amount, bank, cash, minus, type
  useNuiMessage('updatemoney', m => {
    setAmounts({ cash: m.cash, bank: m.bank })
    setChange({ amount: m.amount, minus: m.minus === true })
    later('change', 1000, () => setChange(null))
    if (m.type === 'cash' || m.type === 'bank') reveal(m.type, 2000)
  })

  // ShowAccounts: show one balance for a few seconds
  useNuiMessage('show', m => {
    if (m.type === 'cash') { setAmounts(a => ({ ...a, cash: m.cash })); reveal('cash', 3500) }
    else if (m.type === 'bank') { setAmounts(a => ({ ...a, bank: m.bank })); reveal('bank', 3500) }
  })

  const row = (acc: Account, label: string) => (
    <div className={`flex items-baseline justify-end gap-[0.6rem] transition duration-500 ${visible[acc] ? 'translate-x-0 opacity-100' : 'translate-x-3 opacity-0'}`}>
      <span className="lbl">{label}</span>
      <span className="display text-[2.1rem] tabular-nums text-paper drop-shadow-[0_0.1rem_0.2rem_rgba(0,0,0,0.8)]">{money(amounts[acc])}</span>
    </div>
  )

  return (
    <div id="hud-money" className="fixed right-[2.3rem] top-[3.4rem] flex flex-col items-end gap-[0.1rem]">
      {row('cash', 'Cash')}
      {row('bank', 'Bank')}
      <div className={`display text-[1.9rem] tabular-nums transition duration-300 ${change ? 'opacity-100' : 'opacity-0'}`}
        style={{ color: change?.minus ? 'rgb(var(--err))' : '#3fd17a' }}>
        {change?.minus ? '-' : '+'}&nbsp;{money(change?.amount ?? 0)}
      </div>
    </div>
  )
}
