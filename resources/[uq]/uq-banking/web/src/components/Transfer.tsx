import { useState } from 'react'
import { AccountSelect, Button, Card, Field, TextInput } from './ui'
import type { BankCtx } from './types'

export function Transfer({ ctx }: { ctx: BankCtx }) {
  const [kind, setKind] = useState<'internal' | 'external'>('internal')
  const [from, setFrom] = useState('')
  const [to, setTo] = useState('')
  const [number, setNumber] = useState('')
  const [amount, setAmount] = useState('')
  const [reason, setReason] = useState('')

  const reset = () => { setFrom(''); setTo(''); setNumber(''); setAmount(''); setReason('') }
  const debit = (name: string, value: number, delta: number) =>
    ctx.setAccounts(list => list.map(a => (a.name === name ? { ...a, balance: a.balance + delta * value } : a)))

  const send = async () => {
    const value = Number(amount)
    if (!from || !(value > 0)) return
    if (kind === 'internal') {
      if (!to) return
      const ok = await ctx.call('internalTransfer', { fromAccountName: from, toAccountName: to, amount: value, reason })
      if (!ok) return
      debit(from, value, -1)
      debit(to, value, 1)
      ctx.addStatement(from, reason, value, 'withdraw')
      ctx.addStatement(to, reason, value, 'deposit')
    } else {
      if (!number) return
      const ok = await ctx.call('externalTransfer', { fromAccountName: from, toAccountNumber: number, amount: value, reason })
      if (!ok) return
      debit(from, value, -1)
      ctx.addStatement(from, reason, value, 'withdraw')
    }
    reset()
  }

  const tab = (k: 'internal' | 'external', label: string) => (
    <button
      type="button"
      onClick={() => setKind(k)}
      className={`display h-8 flex-1 rounded-uq text-[0.95rem] tracking-[0.06em] ${kind === k ? 'bg-brand text-on' : 'text-g2 hover:text-paper'}`}
    >
      {label}
    </button>
  )

  return (
    <div className="mx-auto max-w-[26rem]">
      <Card title="Transfer">
        <div className="flex gap-1 rounded-uq border border-g5 bg-g7 p-1">{tab('internal', 'Internal')}{tab('external', 'External')}</div>
        {kind === 'external' && (
          <Field label="Account number"><TextInput type="text" value={number} onChange={e => setNumber(e.target.value)} /></Field>
        )}
        <Field label="From"><AccountSelect accounts={ctx.accounts} value={from} onChange={setFrom} /></Field>
        {kind === 'internal' && <Field label="To"><AccountSelect accounts={ctx.accounts} value={to} onChange={setTo} /></Field>}
        <Field label="Amount"><TextInput type="number" min={0} value={amount} onChange={e => setAmount(e.target.value)} /></Field>
        <Field label="Reason"><TextInput type="text" value={reason} onChange={e => setReason(e.target.value)} /></Field>
        <div className="mt-1"><Button onClick={send}>Transfer</Button></div>
      </Card>
    </div>
  )
}
