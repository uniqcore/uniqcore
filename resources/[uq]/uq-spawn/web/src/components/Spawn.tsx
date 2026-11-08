import { useState } from 'react'
import { debugData, fetchNui, useNuiMessage } from '@uq/kit'

/*
 * Lua contract (client.lua) - unchanged:
 *   showUi            { status, translations? }          show / hide the panel (NUI focus is given by Lua)
 *   setupLocations    { locations, houses, isNew }       spawn points of an existing character
 *   setupAppartements { locations, isNew }               apartment choice of a new character
 * NUI callbacks: setCam { posname, type }, spawnplayer { spawnloc, typeLoc }, chooseAppa { appType }.
 * Lua also registers 'exit' (unfocus + hide). The UI never calls it on purpose: leaving the selector without a spawn
 * would strand the player on the spawn camera, so there is no Esc / close button (same as the old UI).
 */

interface Place { label: string; house?: string }
type Group = 'normal' | 'appartment' | 'house'
type Places = Record<Group, [string, Place][]>
interface Selected { type: string; name: string }

const EMPTY: Places = { normal: [], appartment: [], house: [] }
const NONE: Selected = { type: '', name: '' }

const toEntries = (v: unknown): [string, Place][] => {
  if (!v) return []
  return Array.isArray(v) ? v.map((p, i) => [String(i + 1), p] as [string, Place]) : Object.entries(v as Record<string, Place>)
}

debugData([
  { action: 'showUi', status: true, delay: 300, translations: { where_would_you_like_to_start: 'Where would you like to start?', last_location: 'Last location', confirm: 'Confirm' } },
  {
    action: 'setupLocations', delay: 400, isNew: false,
    locations: {
      legion: { label: 'Legion Square' },
      policedp: { label: 'Police Department' },
      paleto: { label: 'Paleto Bay' },
      motel: { label: 'Motels' },
    },
    houses: [{ house: 'vinewood-1', label: '3 Vinewood Hills' }],
  },
])

export function Spawn() {
  const [show, setShow] = useState(false)
  const [tr, setTr] = useState<Record<string, string>>({})
  const [places, setPlaces] = useState<Places>(EMPTY)
  const [isNew, setIsNew] = useState(false)
  const [sel, setSel] = useState<Selected>(NONE)

  useNuiMessage('showUi', (m: any) => {
    setShow(!!m.status)
    if (m.translations) setTr(m.translations)
  })

  useNuiMessage('setupLocations', (m: any) => {
    setPlaces({
      normal: toEntries(m.locations),
      house: toEntries(m.houses).map(([k, p]) => [p.house ?? k, p] as [string, Place]),
      appartment: [],
    })
    setIsNew(!!m.isNew)
    setSel(NONE)
  })

  useNuiMessage('setupAppartements', (m: any) => {
    setPlaces({ normal: [], house: [], appartment: toEntries(m.locations) })
    setIsNew(!!m.isNew)
    setSel(NONE)
  })

  const t = (key: string) => tr[key] ?? key

  const pick = (type: string, name: string) => {
    if (type === 'normal') fetchNui('setCam', { posname: name, type })
    setSel({ type, name })
  }

  const confirm = () => {
    if (!sel.type || !sel.name) return
    setShow(false)
    if (sel.type === 'appartment') fetchNui('chooseAppa', { appType: sel.name })
    else fetchNui('spawnplayer', { spawnloc: sel.name, typeLoc: sel.type })
  }

  if (!show) return null

  const row = (type: string, name: string, label: string) => {
    const active = sel.type === type && sel.name === name
    return (
      <button
        key={`${type}-${name}`}
        type="button"
        onClick={() => pick(type, name)}
        className={`display h-11 w-full rounded-uq border px-4 text-left text-[1.05rem] tracking-[0.06em] transition-colors ${
          active ? 'border-brand bg-brand text-on' : 'border-g5 bg-g6 text-paper hover:border-brand'
        }`}
      >
        {label}
      </button>
    )
  }

  const canConfirm = !!sel.type && !!sel.name

  return (
    <div className="fixed left-[8vh] top-[10vh] w-[22rem] rounded-uq border border-g5 bg-g7/95" style={{ animation: 'uq-rise .2s ease-out both' }}>
      <div className="border-b border-g5 border-l-[3px] border-l-brand px-5 py-4">
        <div className="display text-[1.35rem] leading-tight text-paper">{t('where_would_you_like_to_start')}</div>
      </div>

      <div className="uq-scroll flex max-h-[62vh] flex-col gap-2 overflow-y-auto p-4">
        {!isNew && row('current', 'current', t('last_location'))}
        {places.normal.map(([name, p]) => row('normal', name, p.label))}
        {places.house.map(([name, p]) => row('house', name, p.label))}
        {places.appartment.map(([name, p]) => row('appartment', name, p.label))}
      </div>

      {canConfirm && (
        <div className="border-t border-g5 p-4">
          <button
            type="button"
            onClick={confirm}
            className="display h-11 w-full rounded-uq bg-brand text-[1.1rem] tracking-[0.08em] text-on hover:bg-brand2"
          >
            {t('confirm')}
          </button>
        </div>
      )}
    </div>
  )
}
