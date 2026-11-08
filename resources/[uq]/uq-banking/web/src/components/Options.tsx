import { useState } from 'react'
import { AccountSelect, Button, Card, Field, TextInput } from './ui'
import type { BankCtx } from './types'

export function Options({ ctx }: { ctx: BankCtx }) {
  const shared = ctx.accounts.filter(a => a.type === 'shared')

  const [pin, setPin] = useState('')
  const [newName, setNewName] = useState('')
  const [newAmount, setNewAmount] = useState('')
  const [edit, setEdit] = useState('')
  const [editName, setEditName] = useState('')
  const [userAccount, setUserAccount] = useState('')
  const [user, setUser] = useState('')
  const [open, setOpen] = useState(false)

  const members = shared.find(a => a.name === userAccount)?.users ?? []
  const suggestions = members.filter(u => u.toLowerCase().includes(user.toLowerCase()))

  const orderCard = async () => {
    if (!pin) return
    if (await ctx.call('orderCard', { pin })) setPin('')
  }

  const openAccount = async () => {
    const amount = Number(newAmount)
    if (!newName || !(amount >= 0)) return
    const ok = await ctx.call('openAccount', { accountName: newName, amount })
    if (ok) {
      ctx.setAccounts(list => [
        ...list.map(a => (a.name === 'checking' ? { ...a, balance: a.balance - amount } : a)),
        { name: newName, type: 'shared', balance: amount, users: [ctx.name] },
      ])
      ctx.addStatement('checking', `Initial deposit for ${newName}`, amount, 'withdraw')
      ctx.addStatement(newName, 'Initial deposit', amount, 'deposit')
    }
    setNewName('')
    setNewAmount('')
  }

  const rename = async () => {
    if (!edit || !editName) return
    if (await ctx.call('renameAccount', { oldName: edit, newName: editName })) {
      ctx.setAccounts(list => list.map(a => (a.name === edit ? { ...a, name: editName } : a)))
      setEdit('')
      setEditName('')
    }
  }

  const remove = async () => {
    if (!edit) return
    if (await ctx.call('deleteAccount', { accountName: edit })) {
      ctx.setAccounts(list => list.filter(a => a.name !== edit))
      setEdit('')
    }
  }

  const changeUser = async (kind: 'addUser' | 'removeUser') => {
    if (!userAccount || !user) return
    if (await ctx.call(kind, { accountName: userAccount, userName: user })) {
      ctx.setAccounts(list =>
        list.map(a => {
          if (a.name !== userAccount) return a
          return { ...a, users: kind === 'addUser' ? [...a.users, user] : a.users.filter(u => u !== user) }
        }),
      )
      setUser('')
    }
  }

  return (
    <div className="grid grid-cols-2 gap-4">
      <Card title="Order debit card">
        <Field label="PIN number"><TextInput type="number" value={pin} onChange={e => setPin(e.target.value)} /></Field>
        <div><Button onClick={orderCard}>Order</Button></div>
      </Card>

      <Card title="Open shared account">
        <div className="grid grid-cols-2 gap-3">
          <Field label="Name"><TextInput type="text" value={newName} onChange={e => setNewName(e.target.value)} /></Field>
          <Field label="Amount"><TextInput type="number" min={0} value={newAmount} onChange={e => setNewAmount(e.target.value)} /></Field>
        </div>
        <div><Button onClick={openAccount}>Open account</Button></div>
      </Card>

      <Card title="Manage shared account">
        <div className="grid grid-cols-2 gap-3">
          <Field label="Account"><AccountSelect accounts={shared} value={edit} onChange={setEdit} /></Field>
          <Field label="New name"><TextInput type="text" value={editName} onChange={e => setEditName(e.target.value)} /></Field>
        </div>
        <div className="flex gap-3">
          <Button tone="danger" onClick={remove}>Delete</Button>
          <Button onClick={rename}>Rename</Button>
        </div>
      </Card>

      <Card title="Manage account users">
        <div className="grid grid-cols-2 gap-3">
          <Field label="Account"><AccountSelect accounts={shared} value={userAccount} onChange={setUserAccount} /></Field>
          <Field label="Citizen ID">
            <div className="relative">
              <TextInput
                type="text"
                value={user}
                onChange={e => setUser(e.target.value)}
                onFocus={() => setOpen(true)}
                onBlur={() => setTimeout(() => setOpen(false), 100)}
              />
              {open && suggestions.length > 0 && (
                <ul className="uq-scroll absolute z-10 mt-1 max-h-32 w-full overflow-y-auto rounded-uq border border-g5 bg-g7 py-1">
                  {suggestions.map(u => (
                    <li key={u}>
                      <button type="button" onMouseDown={() => { setUser(u); setOpen(false) }} className="w-full px-3 py-1.5 text-left text-[0.85rem] text-g2 hover:bg-g5 hover:text-paper">
                        {u}
                      </button>
                    </li>
                  ))}
                </ul>
              )}
            </div>
          </Field>
        </div>
        <div className="flex gap-3">
          <Button onClick={() => changeUser('addUser')}>Add</Button>
          <Button tone="danger" onClick={() => changeUser('removeUser')}>Remove</Button>
        </div>
      </Card>
    </div>
  )
}
