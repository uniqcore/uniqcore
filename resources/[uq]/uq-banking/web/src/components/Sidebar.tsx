import { Account, money } from './ui'

interface Props {
  name: string
  cash: number
  cid: string
  accounts: Account[]
  selected?: string
  onSelect?: (name: string) => void
  onClose: () => void
}

export function Sidebar({ name, cash, cid, accounts, selected, onSelect, onClose }: Props) {
  return (
    <aside className="flex w-[15rem] shrink-0 flex-col border-r border-g5 bg-g6/60 p-4">
      <div className="border-l-[3px] border-l-brand pl-3">
        <div className="display truncate text-[1.4rem] text-paper">{name}</div>
        <div className="mt-1.5 text-[0.85rem] text-g3">
          Cash <span className="ml-1 text-brand">{money(cash)}</span>
        </div>
      </div>

      <div className="lbl mt-5">Accounts</div>
      <ul className="uq-scroll mt-2 flex min-h-0 flex-1 flex-col gap-1.5 overflow-y-auto pr-1">
        {accounts.map(a => {
          const active = a.name === selected
          return (
            <li key={a.name}>
              <button
                type="button"
                disabled={!onSelect}
                onClick={() => onSelect?.(a.name)}
                className={`flex w-full items-center justify-between gap-2 rounded-uq border px-3 py-2 text-left text-[0.85rem] ${
                  active ? 'border-brand bg-brand/10 text-paper' : 'border-g5 bg-g7 text-g2'
                } ${onSelect ? 'hover:border-g4' : 'cursor-default'}`}
              >
                <span className="truncate">{a.name}</span>
                <span className="shrink-0 text-brand">{money(a.balance)}</span>
              </button>
            </li>
          )
        })}
      </ul>

      <button
        type="button"
        onClick={onClose}
        className="display mt-4 h-10 rounded-uq border border-g5 bg-g7 text-[1rem] tracking-[0.06em] text-paper hover:bg-g5"
      >
        Logout
      </button>
      <div className="mt-3 truncate text-center text-[0.7rem] uppercase tracking-[0.1em] text-g3">Account No. {cid}</div>
    </aside>
  )
}
