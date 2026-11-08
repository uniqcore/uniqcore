import { useCallback, useEffect, useRef, useState } from 'react'
import { debugData, fetchNui, useEscClose, useNuiMessage, useTheme } from '@uq/kit'
import { Atm } from './components/Atm'
import { Bank } from './components/Bank'
import { PinPad } from './components/PinPad'
import type { BankCtx, Reply } from './components/types'
import type { Account, Statement } from './components/ui'

/*
 * Lua contract (client.lua) - unchanged:
 *   openBank { accounts[], statements{}, playerData }              the bank counter
 *   openATM  { accounts[], pinNumbers[], playerData }              the ATM (needs the right PIN first)
 * NUI callbacks (each answers { success, message }): closeApp, withdraw, deposit, internalTransfer,
 *   externalTransfer, orderCard, openAccount, renameAccount, deleteAccount, addUser, removeUser.
 */

type Mode = null | 'bank' | 'pin' | 'atm'

interface Raw {
  accounts: Array<{ id?: number; account_name: string; account_type: string; account_balance: number; users: string | string[] }>
  statements?: Record<string, Array<{ id?: number; date: number | string; reason: string; amount: number; statement_type: string; citizenid: string }>>
  pinNumbers?: number[]
  playerData: { citizenid: string; charinfo: { firstname: string }; money: { cash: number } }
}

const parseUsers = (u: string | string[] | undefined): string[] => {
  if (Array.isArray(u)) return u
  try { const v = JSON.parse(u ?? '[]'); return Array.isArray(v) ? v : [] } catch { return [] }
}

debugData([
  {
    action: 'openBank', delay: 400,
    playerData: { citizenid: 'UQ48211', charinfo: { firstname: 'Mert' }, money: { cash: 1850 } },
    accounts: [
      { id: 1, account_name: 'checking', account_type: 'checking', account_balance: 24850, users: '[]' },
      { id: 2, account_name: 'savings', account_type: 'savings', account_balance: 120400, users: '[]' },
      { id: 3, account_name: 'garage-fund', account_type: 'shared', account_balance: 8200, users: '["UQ48211","UQ77310"]' },
    ],
    statements: {
      checking: [
        { id: 1, date: 1762300800000, reason: 'Salary', amount: 3200, statement_type: 'deposit', citizenid: 'UQ48211' },
        { id: 2, date: 1762387200000, reason: 'Rent', amount: 1100, statement_type: 'withdraw', citizenid: 'UQ48211' },
        { id: 3, date: 1762473600000, reason: 'Vehicle repair', amount: 460, statement_type: 'withdraw', citizenid: 'UQ48211' },
        { id: 4, date: 1762560000000, reason: 'Refund', amount: 75, statement_type: 'deposit', citizenid: 'UQ48211' },
      ],
    },
  },
])

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  const [mode, setMode] = useState<Mode>(null)
  const [name, setName] = useState('')
  const [cid, setCid] = useState('')
  const [cash, setCashState] = useState(0)
  const [accounts, setAccountsState] = useState<Account[]>([])
  const [statements, setStatements] = useState<Record<string, Statement[]>>({})
  const [notice, setNotice] = useState<{ message: string; kind: 'success' | 'error' } | null>(null)
  const pending = useRef<Raw | null>(null)
  const timer = useRef<number>()

  const load = (raw: Raw) => {
    setName(raw.playerData.charinfo.firstname)
    setCid(raw.playerData.citizenid)
    setCashState(raw.playerData.money.cash)
    setAccountsState(
      raw.accounts.map(a => ({ id: a.id, name: a.account_name, type: a.account_type, balance: a.account_balance, users: parseUsers(a.users) })),
    )
  }

  useNuiMessage('openBank', (m: any) => {
    const raw = m as Raw
    load(raw)
    setStatements(
      Object.fromEntries(
        Object.entries(raw.statements ?? {}).map(([k, rows]) => [
          k,
          rows.map(s => ({ id: s.id, date: s.date, reason: s.reason, amount: s.amount, type: s.statement_type, user: s.citizenid })),
        ]),
      ),
    )
    setMode('bank')
  })

  useNuiMessage('openATM', (m: any) => {
    pending.current = m as Raw
    setStatements({})
    setMode('pin')
  })

  const close = useCallback(() => {
    setMode(null)
    pending.current = null
    setNotice(null)
    fetchNui('closeApp')
  }, [])
  useEscClose(close, mode !== null)

  useEffect(() => () => window.clearTimeout(timer.current), [])

  const notify = useCallback((message: string, kind: 'success' | 'error') => {
    setNotice({ message, kind })
    window.clearTimeout(timer.current)
    timer.current = window.setTimeout(() => setNotice(null), 3000)
  }, [])

  const call = useCallback(
    async (event: string, payload: Record<string, unknown>) => {
      const res = await fetchNui<Reply>(event, payload, { success: true, message: 'Done' })
      if (res?.message) notify(res.message, res.success ? 'success' : 'error')
      return !!res?.success
    },
    [notify],
  )

  const ctx: BankCtx = {
    name, cid, cash, accounts, statements,
    setCash: fn => setCashState(fn),
    setAccounts: fn => setAccountsState(fn),
    addStatement: (account, reason, amount, type) =>
      setStatements(s => ({ ...s, [account]: [...(s[account] ?? []), { date: Date.now(), user: cid, reason, amount, type }] })),
    call,
    notify,
  }

  const tryPin = (pin: string) => {
    const raw = pending.current
    if (!raw) return false
    if (!Array.from(raw.pinNumbers ?? []).includes(parseInt(pin, 10))) return false
    load(raw)
    setMode('atm')
    return true
  }

  return (
    <>
      {mode === 'bank' && <Bank ctx={ctx} onClose={close} />}
      {mode === 'atm' && <Atm ctx={ctx} onClose={close} />}
      {mode === 'pin' && <PinPad onSubmit={tryPin} onClose={close} />}

      {notice && mode && (
        <div className="pointer-events-none fixed inset-x-0 top-[6vh] flex justify-center">
          <div
            className={`display rounded-uq border px-5 py-3 text-[1rem] tracking-[0.04em] ${
              notice.kind === 'success' ? 'border-brand/50 bg-g7/95 text-brand' : 'border-err/50 bg-g7/95 text-err'
            }`}
            style={{ animation: 'uq-rise .2s ease-out both' }}
          >
            {notice.message}
          </div>
        </div>
      )}
    </>
  )
}
