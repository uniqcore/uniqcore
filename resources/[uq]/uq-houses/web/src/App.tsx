import { useEffect, useRef, useState } from 'react'
import { debugData, fetchNui, useNuiType, useTheme } from '@uq/kit'
import logo from './assets/dynasty8-logo.png'

/*
 * Lua contract (client/main.lua, client/decorate.lua) - unchanged, fields are sent next to `type`.
 *   toggle { status }                          show / hide the purchase contract
 *   setupContract { firstname, lastname, street, houseprice, brokerfee, bankfee, taxes, totalprice }
 *   frontcam { toggle, label }                 front door camera overlay
 *   openObjects { furniture }                  open the decoration menu (Config.Furniture, Lua gives NUI focus)
 *   closeUI                                    close the decoration menu
 *   objectLoaded                               the preview object finished loading
 *   buyOption                                  ask to confirm buying the placed object
 * NUI callbacks: HasEnoughMoney (no-op, answered 'ok'), buy, exit (contract); closedecorations, toggleCursor, ResetSelectedProp, chooseobject, removeObject,
 *   spawnobject, buySelectedObject, cancelSelectedObject, setupMyObjects, selectOwnedObject, editOwnedObject,
 *   deselectOwnedObject, deleteSelectedObject (decorating).
 */

const furniture = {
  seating: { label: 'Seating', items: [{ label: 'Armchair', object: 'prop_chair_01a', price: 450 }, { label: 'Sofa', object: 'prop_couch_01', price: 1200 }] },
  tables: { label: 'Tables', items: [{ label: 'Coffee table', object: 'prop_table_01', price: 300 }] },
}

debugData([
  { type: 'toggle', status: true, delay: 300 },
  { type: 'setupContract', firstname: 'John', lastname: 'Doe', street: '2044 Vinewood Hills', houseprice: 250000, brokerfee: 12500, bankfee: 25000, taxes: 15000, totalprice: 302500 },
  { type: 'frontcam', toggle: true, label: '2044 Vinewood Hills' },
  { type: 'openObjects', furniture },
])

const money = (n: unknown) => `$ ${(Number(n) || 0).toLocaleString('en')}`

type Item = { label: string; object: string; price: number }
type Category = { label: string; items: Item[] }
type Owned = { hashname: string; [key: string]: any }
type Row = { key: string; name: string; price?: number; data: any; owned: boolean }

const btn = 'rounded-uq border border-g5 bg-g6 px-4 py-2 text-[0.8rem] font-semibold uppercase tracking-[0.14em] text-paper transition-colors hover:bg-brand hover:text-on'

function Contract({ info, onBuy, onCancel }: { info: any; onBuy: () => void; onCancel: () => void }) {
  const rows: [string, number][] = [
    ['House price', info.houseprice], ['Agency fees (5%)', info.brokerfee], ['Bank fees (10%)', info.bankfee], ['Government tax (6%)', info.taxes],
  ]
  return (
    <div className="fixed inset-0 flex items-center justify-center">
      <div className="w-[34rem] rounded-uq border border-g5 bg-g7/95 p-6" style={{ animation: 'uq-rise .2s ease-out both' }}>
        <div className="flex items-center justify-between">
          <img src={logo} alt="" className="h-12 object-contain" />
          <div className="lbl">Welcome {info.firstname} {info.lastname}</div>
        </div>
        <div className="display mt-4 text-[1.6rem]">Property purchase contract</div>
        <div className="mt-1 text-[0.9rem] text-g2">{info.street}</div>
        <div className="mt-4 space-y-1">
          {rows.map(([label, value]) => (
            <div key={label} className="flex items-center justify-between rounded-uq bg-g6 px-4 py-2">
              <span className="lbl">{label}</span><span className="text-[0.95rem]">{money(value)}</span>
            </div>
          ))}
          <div className="flex items-center justify-between rounded-uq bg-g6 px-4 py-3">
            <span className="lbl">Total cost</span><span className="display text-[1.6rem] text-brand">{money(info.totalprice)}</span>
          </div>
        </div>
        <div className="mt-4 grid grid-cols-2 gap-2">
          <button className={btn} onClick={onCancel}>Cancel</button>
          <button className="rounded-uq bg-brand px-4 py-2 text-[0.8rem] font-semibold uppercase tracking-[0.14em] text-on" onClick={onBuy}>Buy house</button>
        </div>
      </div>
    </div>
  )
}

export default function App() {
  useTheme() // brand color / radius / font come from uq-ui

  const [contractOpen, setContractOpen] = useState(false)
  const [contract, setContract] = useState<any>({})
  const [cam, setCam] = useState({ on: false, label: '' })

  const [deco, setDeco] = useState(false)
  const [cats, setCats] = useState<Record<string, Category>>({})
  const [tab, setTab] = useState<'objects' | 'mine' | null>(null)
  const [showCats, setShowCats] = useState(false)
  const [rows, setRows] = useState<Row[] | null>(null)
  const [selKey, setSelKey] = useState<string | null>(null)
  const [loading, setLoading] = useState(false)
  const [confirm, setConfirm] = useState(false)
  const [ownedSelected, setOwnedSelected] = useState(false)
  // object the next Enter / buy refers to (same role as `selectedObjectData` in the old script)
  const dataRef = useRef<any>(null)
  const [, force] = useState(0)

  const resetMenu = () => {
    setTab(null); setShowCats(false); setRows(null); setSelKey(null); setLoading(false); setConfirm(false); setOwnedSelected(false)
    dataRef.current = null
  }

  useNuiType('toggle', (m) => setContractOpen(!!m.status))
  useNuiType('setupContract', (m) => setContract(m))
  useNuiType('frontcam', (m) => setCam({ on: !!m.toggle, label: m.label ?? '' }))
  useNuiType('openObjects', (m) => { setCats(m.furniture ?? {}); setDeco(true) })
  useNuiType('closeUI', () => closeDeco())
  useNuiType('objectLoaded', () => setLoading(false))
  useNuiType('buyOption', () => setConfirm(true))

  const closeDeco = () => {
    setDeco(false); resetMenu()
    fetchNui('closedecorations')
  }

  const loadMine = async (): Promise<Row[]> => {
    const list = await fetchNui<Owned[]>('setupMyObjects', {}, [])
    const next = (Array.isArray(list) ? list : []).map((o, i) => ({ key: `my-${i}`, name: o.hashname, data: o, owned: true }))
    setRows(next)
    return next
  }

  const onHeader = (which: 'objects' | 'mine') => {
    if (which === 'objects') {
      if (tab === 'objects') { setTab(null); setShowCats(false) }
      else { setTab('objects'); setRows(null); setShowCats(true) }
    } else if (tab === 'mine') { setTab(null); setRows(null) }
    else { setTab('mine'); setShowCats(false); loadMine() }
    setSelKey(null); setOwnedSelected(false)
    fetchNui('ResetSelectedProp')
  }

  const onCategory = (key: string) => {
    const items = cats[key]?.items ?? []
    setRows(items.map((it, i) => ({ key: `new-${i}`, name: it.label, price: it.price, data: it, owned: false })))
    setSelKey(null)
  }

  const onRow = (row: Row) => {
    if (row.owned) {
      if (selKey === row.key) { setSelKey(null); setOwnedSelected(false); dataRef.current = null; fetchNui('deselectOwnedObject') }
      else {
        setSelKey(row.key); setOwnedSelected(true); dataRef.current = row.data
        fetchNui('selectOwnedObject', { objectData: row.data })
        setShowCats(true) // the footer then only offers "Remove"
      }
    } else if (selKey === row.key) { setSelKey(null); fetchNui('removeObject') }
    else { setSelKey(row.key); setLoading(true); fetchNui('chooseobject', { object: row.data.object }) }
  }

  const removeOwned = () => {
    setRows(null); setShowCats(false); setTab(null); setOwnedSelected(false); setSelKey(null); dataRef.current = null
    fetchNui('deleteSelectedObject')
  }

  const buy = () => {
    fetchNui('buySelectedObject', { price: dataRef.current?.price })
    dataRef.current = null; setConfirm(false); force((n) => n + 1)
  }
  const cancelBuy = () => {
    fetchNui('cancelSelectedObject')
    dataRef.current = null; setConfirm(false)
  }

  // Enter places the selected object, Esc closes, F5 toggles the cursor
  const latest = useRef({ deco, confirm, rows, selKey, ownedSelected })
  latest.current = { deco, confirm, rows, selKey, ownedSelected }
  const enterRef = useRef<() => void>(() => {})
  enterRef.current = async () => {
    const s = latest.current
    if (dataRef.current && !s.confirm) {
      const objectData = dataRef.current
      dataRef.current = null
      await fetchNui('editOwnedObject', { objectData })
      setSelKey(null); setOwnedSelected(false)
      setTab('mine'); setShowCats(false)
      loadMine()
    } else if (s.selKey && !s.confirm) {
      const row = s.rows?.find((r) => r.key === s.selKey)
      if (row && !row.owned) {
        dataRef.current = row.data
        fetchNui('spawnobject', { object: row.data.object })
        setRows(null)
      }
      setSelKey(null)
    }
  }
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (!latest.current.deco) return
      if (e.key === 'F5') fetchNui('toggleCursor')
      else if (e.key === 'Enter') enterRef.current()
      else if (e.key === 'Escape') closeDeco()
    }
    window.addEventListener('keyup', onKey)
    return () => window.removeEventListener('keyup', onKey)
  }, [])

  return (
    <>
      {contractOpen && <Contract info={contract} onBuy={async () => { await fetchNui('HasEnoughMoney'); fetchNui('buy') }} onCancel={() => fetchNui('exit')} />}

      {cam.on && (
        <div className="pointer-events-none fixed left-[3vh] top-[3vh] rounded-uq border border-g5 bg-g7/90 px-4 py-3">
          <div className="display text-[1.2rem]">{cam.label}</div>
          <div className="lbl mt-1">#Frontdoor</div>
          <div className="mt-1 flex items-center gap-2 text-[0.75rem] font-semibold uppercase tracking-[0.14em] text-brand">
            <span className="h-2 w-2 rounded-full bg-brand" />Connected
          </div>
        </div>
      )}

      {deco && (
        <div className="fixed inset-0">
          <div className="absolute left-1/2 top-[3vh] flex -translate-x-1/2 gap-2 rounded-uq border border-g5 bg-g7/95 p-2" style={{ animation: 'uq-rise .2s ease-out both' }}>
            <button className={`${btn} ${tab === 'objects' ? '!bg-brand !text-on' : ''}`} onClick={() => onHeader('objects')}>Objects</button>
            <button className={btn} onClick={closeDeco}>Close</button>
            <button className={`${btn} ${tab === 'mine' ? '!bg-brand !text-on' : ''}`} onClick={() => onHeader('mine')}>My objects</button>
          </div>

          <div className="absolute left-[3vh] top-1/2 w-[22rem] -translate-y-1/2 rounded-uq border border-g5 bg-g7/95 p-4">
            <div className="lbl mb-2">Controls</div>
            <ul className="space-y-1 text-[0.85rem] text-g2">
              <li>Arrow keys: move the object</li>
              <li>Hold Left Shift: rotate</li>
              <li>Left Alt: place where you look</li>
              <li>Enter: buy and place the object</li>
              <li>F5: switch between menu and placement mode</li>
              <li>Esc: leave decoration mode</li>
            </ul>
          </div>

          {confirm && (
            <div className="absolute left-1/2 top-1/2 w-[26rem] -translate-x-1/2 -translate-y-1/2 rounded-uq border border-g5 bg-g7 p-5">
              <p className="text-[1rem]">Are you sure you want to purchase the item for ${dataRef.current?.price}?</p>
              <div className="mt-4 grid grid-cols-2 gap-2">
                <button className="rounded-uq bg-brand px-4 py-2 text-[0.8rem] font-semibold uppercase tracking-[0.14em] text-on" onClick={buy}>Yes</button>
                <button className={btn} onClick={cancelBuy}>No</button>
              </div>
            </div>
          )}

          {(rows || (showCats && tab) || ownedSelected) && (
            <div className="absolute bottom-[3vh] left-1/2 w-[46rem] -translate-x-1/2 rounded-uq border border-g5 bg-g7/95 p-3">
              {showCats && (
                <div className="mb-2 flex flex-wrap gap-2">
                  {ownedSelected
                    ? <button className={btn} onClick={removeOwned}>Remove</button>
                    : Object.entries(cats).map(([key, c]) => <button key={key} className={btn} onClick={() => onCategory(key)}>{c.label}</button>)}
                </div>
              )}
              {loading && <div className="lbl mb-2 text-brand">Loading object...</div>}
              {rows && (
                <div className={`grid max-h-[28vh] grid-cols-2 gap-2 overflow-y-auto ${loading ? 'pointer-events-none opacity-60' : ''}`}>
                  {rows.map((r) => (
                    <button
                      key={r.key}
                      onClick={() => onRow(r)}
                      className={`flex items-center justify-between rounded-uq border px-3 py-2 text-left text-[0.9rem] transition-colors ${selKey === r.key ? 'border-brand bg-g5' : 'border-g5 bg-g6 hover:border-g3'}`}
                    >
                      <span>{r.name}</span>
                      <span className="text-brand">{r.owned ? 'OWNED' : money(r.price).replace('$ ', '$')}</span>
                    </button>
                  ))}
                  {rows.length === 0 && <div className="lbl col-span-2 py-2 text-center">Nothing here</div>}
                </div>
              )}
            </div>
          )}
        </div>
      )}
    </>
  )
}
