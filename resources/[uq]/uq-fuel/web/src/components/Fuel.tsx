import { useState } from 'react'
import { debugData, fetchNui, useEscClose, useNuiMessage } from '@uq/kit'
import { MAX_LITER, TRANSLATIONS } from '../lib'

/*
 * Lua contract (client/main.lua) - unchanged:
 *   show        { price, currentFuel }   open the pump menu (NUI focus is given by Lua)
 *   hide                                 close it
 *   setLanguage { language }             uq_locale convar (en / es / nl, falls back to en)
 * NUI callbacks: close, refill { liter }.
 */

debugData([
  { action: 'setLanguage', language: 'en', delay: 200 },
  { action: 'show', price: 5, currentFuel: 38, delay: 400 },
])

const clamp = (v: number, max: number) => Math.min(Math.max(Number.isFinite(v) ? v : 0, 0), max)

export function Fuel() {
  const [open, setOpen] = useState(false)
  const [lang, setLang] = useState('en')
  const [literPrice, setLiterPrice] = useState(5)
  const [current, setCurrent] = useState(0)
  const [liter, setLiter] = useState(0)

  const t = TRANSLATIONS[lang] ?? TRANSLATIONS.en
  const room = MAX_LITER - current

  useNuiMessage('setLanguage', (m: any) => setLang(m.language))
  useNuiMessage('show', (m: any) => {
    setLiterPrice(Number(m.price) || 0)
    setCurrent(Math.floor(Number(m.currentFuel) || 0))
    setLiter(0)
    setOpen(true)
  })
  useNuiMessage('hide', () => setOpen(false))

  const close = () => fetchNui('close')
  useEscClose(close, open)

  if (!open) return null

  const price = Math.floor(liter * literPrice)
  const fill = ((current + liter) / MAX_LITER) * 100

  const onLiter = (v: string) => setLiter(clamp(parseFloat(v), room))
  const onPrice = (v: string) => setLiter(clamp(literPrice > 0 ? Math.floor(parseFloat(v) / literPrice) : 0, room))

  const submit = (e: React.FormEvent) => {
    e.preventDefault()
    if (liter === 0 || price === 0) return
    fetchNui('refill', { liter })
    setLiter(0)
  }

  const [before, after] = t.vehicle_fuel.split('{capacity}')

  return (
    <div className="fixed right-[8vh] top-1/2 flex -translate-y-1/2 overflow-hidden rounded-uq border border-g5 bg-g7/95" style={{ animation: 'uq-rise .2s ease-out both' }}>
      <div className="flex w-14 items-end border-r border-g5 bg-g6 p-2">
        <div className="relative h-56 w-full overflow-hidden rounded-uq bg-g7">
          <div className="absolute bottom-0 left-0 w-full bg-brand" style={{ height: `${fill}%`, transition: 'height .2s ease-out' }} />
        </div>
      </div>

      <form onSubmit={submit} className="w-[19rem] p-5" aria-label="Fuel purchase form">
        <div className="display border-l-[3px] border-l-brand pl-3 text-[1.5rem] leading-none text-paper">{t.fuel}</div>
        <p className="mt-3 text-[0.85rem] leading-snug text-g3">
          {before}<span className="font-semibold text-paper">{current}</span>{after}
        </p>

        <label className="mt-5 block text-[0.75rem] uppercase tracking-[0.08em] text-g3" htmlFor="liter">{t.liters}</label>
        <input
          id="liter" type="number" min={0} max={room} step={1} value={liter}
          onChange={(e) => onLiter(e.target.value)}
          className="mt-1 h-10 w-full rounded-uq border border-g5 bg-g6 px-3 text-[1rem] text-paper outline-none focus:border-brand"
        />

        <label className="mt-3 block text-[0.75rem] uppercase tracking-[0.08em] text-g3" htmlFor="price">{t.price}</label>
        <input
          id="price" type="number" min={0} max={Math.floor(room * literPrice)} step={literPrice || 1} value={price}
          onChange={(e) => onPrice(e.target.value)}
          className="mt-1 h-10 w-full rounded-uq border border-g5 bg-g6 px-3 text-[1rem] text-paper outline-none focus:border-brand"
        />

        <button
          type="submit"
          className="display mt-5 h-11 w-full rounded-uq bg-brand text-[1.1rem] tracking-[0.08em] text-on hover:bg-brand2"
        >
          {t.refill}
        </button>
      </form>
    </div>
  )
}
