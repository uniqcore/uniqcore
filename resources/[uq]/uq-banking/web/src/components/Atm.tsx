import { Sidebar } from './Sidebar'
import { Money } from './Money'
import { Center } from './ui'
import type { BankCtx } from './types'

export function Atm({ ctx, onClose }: { ctx: BankCtx; onClose: () => void }) {
  return (
    <Center>
    <div
      className="flex h-[30rem] w-[48rem] max-w-[96vw] overflow-hidden rounded-uq border border-g5 bg-g7/95"
      style={{ animation: 'uq-rise .2s ease-out both' }}
    >
      <Sidebar name={ctx.name} cash={ctx.cash} cid={ctx.cid} accounts={ctx.accounts} onClose={onClose} />
      <main className="flex min-w-0 flex-1 items-center p-5">
        <div className="w-full"><Money ctx={ctx} atm /></div>
      </main>
    </div>
    </Center>
  )
}
