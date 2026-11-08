import { useCallback, useState } from 'react'
import { debugData, fetchNui, useEscClose, useNuiMessage, useTheme } from '@uq/kit'

/*
 * Lua contract (client.lua) - unchanged. Flat messages, NUI focus is given by Lua:
 *   sellVehicle | buyVehicle { showTakeBackOption, bizName, sellerData { firstname, lastname, account, phone }, plate,
 *                              vehicleData { desc, price } (buy only) }
 * NUI callbacks: sellVehicle { price, desc }, buyVehicle, takeVehicleBack, close.
 */

type Mode = 'sellVehicle' | 'buyVehicle'

interface Seller { firstname: string; lastname: string; account: string; phone: string }
interface Msg {
  action: Mode
  showTakeBackOption?: boolean
  bizName: string
  sellerData: Seller
  plate: string
  vehicleData?: { desc: string; price: number | string }
}

debugData([
  {
    action: 'buyVehicle', delay: 400, showTakeBackOption: false, bizName: "Vehicle Sales Contract - Larry's Vehicle Sales",
    sellerData: { firstname: 'Mert', lastname: 'Aydin', account: 'UQ01B4821', phone: '555-0142' }, plate: 'UQ 4821',
    vehicleData: { desc: 'Low mileage, fresh service, new tires. Clean title.', price: 38500 },
  },
])

// same split as the old UI: 19% tax, 4% dealer cut, 77% yield
const cut = (price: string, pct: number) => ((Number(price) || 0) / 100 * pct).toFixed(0)

function Row({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <div>
      <div className="lbl">{label}</div>
      <div className="mt-1.5 min-h-[2.5rem] rounded-uq border border-g5 bg-g6 px-3 py-2.5 text-[0.95rem] text-paper">{children}</div>
    </div>
  )
}

function Price({ label, value, strong }: { label: string; value: string; strong?: boolean }) {
  return (
    <div className="flex items-center justify-between border-b border-g5 py-2 last:border-0">
      <span className="lbl">{label}</span>
      <span className={strong ? 'display text-[1.3rem] text-brand' : 'text-[0.95rem] text-paper'}>${value}</span>
    </div>
  )
}

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui
  const [msg, setMsg] = useState<Msg | null>(null)
  const [desc, setDesc] = useState('')
  const [price, setPrice] = useState('')
  const [errors, setErrors] = useState<string[]>([])

  useNuiMessage('sellVehicle', (m: any) => open(m))
  useNuiMessage('buyVehicle', (m: any) => open(m))

  function open(m: Msg) {
    setMsg(m)
    setErrors([])
    setDesc(m.vehicleData?.desc ?? '')
    setPrice(m.vehicleData?.price !== undefined ? String(m.vehicleData.price) : '')
  }

  const close = useCallback(() => {
    setMsg(null)
    setDesc('')
    setPrice('')
    setErrors([])
    fetchNui('close')
  }, [])
  useEscClose(close, !!msg)

  if (!msg) return null
  const selling = msg.action === 'sellVehicle'
  const s = msg.sellerData

  const sell = () => {
    if (price.trim() === '') return setErrors(['Sale price required'])
    if (isNaN(Number(price))) return setErrors(['Price must be a numeric value only'])
    fetchNui('sellVehicle', { price, desc })
    close()
  }
  const act = (event: 'buyVehicle' | 'takeVehicleBack') => { fetchNui(event); close() }

  const btn = 'display h-11 flex-1 rounded-uq text-[1.1rem] tracking-[0.06em]'

  return (
    <div className="pointer-events-none fixed inset-0 flex items-center justify-center">
      <div className="pointer-events-auto w-[34rem] max-w-[96vw] overflow-hidden rounded-uq border border-g5 bg-g7/95" style={{ animation: 'uq-rise .2s ease-out both' }}>
        <div className="border-b border-g5 border-l-[3px] border-l-brand px-5 py-4">
          <div className="display text-[1.4rem] leading-tight text-paper">{msg.bizName}</div>
        </div>

        <div className="uq-scroll flex max-h-[80vh] flex-col gap-3 overflow-y-auto p-5">
          <div className="grid grid-cols-2 gap-3">
            <Row label="Name of seller">{s.firstname} {s.lastname}</Row>
            <Row label="Bank account number">{s.account}</Row>
            <Row label="Telephone number">{s.phone}</Row>
            <Row label="Vehicle license plate">{msg.plate}</Row>
          </div>

          <div>
            <div className="lbl">Vehicle description{selling ? ' (max 500)' : ''}</div>
            {selling ? (
              <textarea
                value={desc}
                maxLength={500}
                rows={3}
                onChange={e => setDesc(e.target.value)}
                placeholder="Enter your vehicle description here"
                className="mt-1.5 w-full resize-none rounded-uq border border-g5 bg-g6 px-3 py-2.5 text-[0.95rem] text-paper outline-none placeholder:text-g4 focus:border-brand"
              />
            ) : (
              <div className="mt-1.5 min-h-[4.5rem] whitespace-pre-wrap rounded-uq border border-g5 bg-g6 px-3 py-2.5 text-[0.95rem] text-paper">{desc}</div>
            )}
          </div>

          {selling ? (
            <>
              <div>
                <div className="lbl">Selling price</div>
                <input
                  type="text"
                  inputMode="numeric"
                  value={price}
                  onChange={e => setPrice(e.target.value)}
                  placeholder="Enter vehicle price here"
                  className="mt-1.5 h-10 w-full rounded-uq border border-g5 bg-g6 px-3 text-[0.95rem] text-paper outline-none placeholder:text-g4 focus:border-brand"
                />
              </div>
              <div className="rounded-uq border border-g5 bg-g6 px-4 py-1">
                <Price label="Tax" value={cut(price, 19)} />
                <Price label="Dealer cut" value={cut(price, 4)} />
                <Price label="Total yield" value={cut(price, 77)} strong />
              </div>
            </>
          ) : (
            <div className="rounded-uq border border-g5 bg-g6 px-4 py-1"><Price label="Vehicle price" value={String(price)} strong /></div>
          )}

          {errors.length > 0 && (
            <ul className="rounded-uq border border-err/40 bg-err/10 px-4 py-2 text-[0.85rem] text-err">
              {errors.map(e => <li key={e}>{e}</li>)}
            </ul>
          )}

          <div className="mt-1 flex gap-3">
            {selling && <button type="button" onClick={sell} className={`${btn} bg-brand text-on hover:bg-brand2`}>Sell</button>}
            {!selling && <button type="button" onClick={() => act('buyVehicle')} className={`${btn} bg-brand text-on hover:bg-brand2`}>Buy</button>}
            {msg.showTakeBackOption && (
              <button type="button" onClick={() => act('takeVehicleBack')} className={`${btn} border border-g5 bg-g6 text-paper hover:bg-g5`}>Take back</button>
            )}
          </div>
        </div>
      </div>
    </div>
  )
}
