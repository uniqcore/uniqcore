import type { Account, Statement } from './ui'

export interface Reply { success?: boolean; message?: string }

/** Everything the bank and ATM screens share. State lives in App.tsx. */
export interface BankCtx {
  name: string
  cid: string
  cash: number
  accounts: Account[]
  statements: Record<string, Statement[]>
  setCash: (fn: (c: number) => number) => void
  setAccounts: (fn: (a: Account[]) => Account[]) => void
  addStatement: (account: string, reason: string, amount: number, type: 'deposit' | 'withdraw') => void
  /** POST a NUI callback, show the reply message as a notification, resolve true on success */
  call: (event: string, payload: Record<string, unknown>) => Promise<boolean>
  notify: (message: string, kind: 'success' | 'error') => void
}
