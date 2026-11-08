import type { ReactNode } from 'react'

export interface Account {
  id?: number
  name: string
  type: string
  balance: number
  users: string[]
}

export interface Statement {
  id?: number
  date: number | string
  reason: string
  amount: number
  type: string
  user: string
}

export const money = (n: number) => `$${new Intl.NumberFormat('en-US').format(Number(n) || 0)}`

export const fmtDate = (t: number | string) => {
  const d = new Date(parseInt(String(t), 10))
  if (Number.isNaN(d.getTime())) return ''
  const p = (v: number) => String(v).padStart(2, '0')
  return `${p(d.getMonth() + 1)}/${p(d.getDate())}/${d.getFullYear()}`
}

const field = 'h-10 w-full rounded-uq border border-g5 bg-g6 px-3 text-[0.95rem] text-paper outline-none transition-colors placeholder:text-g4 focus:border-brand'

export function Field({ label, children }: { label: string; children: ReactNode }) {
  return (
    <label className="block">
      <span className="lbl">{label}</span>
      <div className="mt-1.5">{children}</div>
    </label>
  )
}

export function TextInput(props: React.InputHTMLAttributes<HTMLInputElement>) {
  return <input {...props} className={`${field} ${props.className ?? ''}`} />
}

export function AccountSelect({ accounts, value, onChange }: { accounts: Account[]; value: string; onChange: (name: string) => void }) {
  return (
    <select value={value} onChange={e => onChange(e.target.value)} className={`${field} cursor-pointer`}>
      <option value="">Select account</option>
      {accounts.map(a => <option key={a.name} value={a.name} className="bg-g7">{a.name} ({money(a.balance)})</option>)}
    </select>
  )
}

export function Button({ children, onClick, tone = 'brand', disabled }: { children: ReactNode; onClick: () => void; tone?: 'brand' | 'ghost' | 'danger'; disabled?: boolean }) {
  const tones = {
    brand: 'bg-brand text-on hover:bg-brand2',
    ghost: 'bg-g6 text-paper hover:bg-g5 border border-g5',
    danger: 'bg-err/15 text-err hover:bg-err/25 border border-err/40',
  }
  return (
    <button
      type="button"
      disabled={disabled}
      onClick={onClick}
      className={`display h-10 min-w-[6.5rem] rounded-uq px-5 text-[1rem] tracking-[0.06em] disabled:cursor-not-allowed disabled:opacity-50 ${tones[tone]}`}
    >
      {children}
    </button>
  )
}

export function Card({ title, children }: { title: string; children: ReactNode }) {
  return (
    <section className="rounded-uq border border-g5 bg-g6 p-4">
      <div className="display mb-3 text-[1.1rem] text-paper">{title}</div>
      <div className="flex flex-col gap-3">{children}</div>
    </section>
  )
}

export function CloseIcon() {
  return (
    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round">
      <path d="M6 6l12 12M18 6L6 18" />
    </svg>
  )
}

/** Centers a panel without using transform, because the uq-rise animation owns `transform`. */
export function Center({ children }: { children: ReactNode }) {
  return <div className="pointer-events-none fixed inset-0 flex items-center justify-center [&>*]:pointer-events-auto">{children}</div>
}
