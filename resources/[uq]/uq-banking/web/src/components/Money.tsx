import { useState } from 'react'
import { AccountSelect, Button, Card, Field, TextInput } from './ui'
import type { BankCtx } from './types'

/** Withdraw (+ deposit when `bank`) on one account. Used by the bank "Money" tab and by the ATM. */
export function Money({ ctx, atm }: { ctx: BankCtx; atm?: boolean }) {
  const [account, setAccount] = useState('')
  const [amount, setAmount] = useState('')
  const [reason, setReason] = useState('')

  const run = async (kind: 'withdraw' | 'deposit') => {
    const value = Number(amount)
    if (!account || !(value > 0)) return
    const ok = await ctx.call(kind, { accountName: account, amount: value, reason })
    if (!ok) return
    ctx.setAccounts(list => list.map(a => (a.name === account ? { ...a, balance: a.balance + (kind === 'deposit' ? value : -value) } : a)))
    ctx.setCash(c => c + (kind === 'deposit' ? -value : value))
    ctx.addStatement(account, reason, value, kind)
    setAmount('')
    setReason('')
    setAccount('')
  }

  return (
    <div className="mx-auto max-w-[26rem]">
      <Card title={atm ? 'Withdraw' : 'Money management'}>
        <Field label="Account"><AccountSelect accounts={ctx.accounts} value={account} onChange={setAccount} /></Field>
        <Field label="Amount"><TextInput type="number" min={0} value={amount} onChange={e => setAmount(e.target.value)} /></Field>
        <Field label="Reason"><TextInput type="text" value={reason} onChange={e => setReason(e.target.value)} /></Field>
        <div className="mt-1 flex gap-3">
          <Button onClick={() => run('withdraw')}>Withdraw</Button>
          {!atm && <Button tone="ghost" onClick={() => run('deposit')}>Deposit</Button>}
        </div>
      </Card>
    </div>
  )
}
