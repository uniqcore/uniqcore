import { useCallback, useEffect, useRef, useState } from 'react'
import { debugData, fetchNui, useNuiMessage } from '@uq/kit'
import { FALLBACKS } from '../lib/translations'
import { validateCharacter } from '../lib/validation'

/*
 * Lua contract (client.lua) - unchanged:
 *   ui                { toggle, nChar, translations, countries, customNationality, enableDeleteButton }
 *                     toggle = true: loading screen, then the character list; toggle = false: hide everything
 *   setupCharacters   { characters[] }   answer to the setupCharacters callback
 * NUI callbacks: setupCharacters, removeBlur, cDataPed { cData }, selectCharacter { cData }, removeCharacter { citizenid },
 *                createNewCharacter { firstname, lastname, nationality, birthdate, gender, cid }.
 * Lua also registers 'closeUI' and 'disconnectButton'. The UI never called them (the selector has no close / disconnect button),
 * and the 'closeUI' handler reads a `data` variable it does not define.
 */

interface Character {
  cid: number
  citizenid: string
  job?: { label?: string }
  money?: { cash?: number; bank?: number }
  charinfo?: { firstname?: string; lastname?: string }
}

type Screen = 'none' | 'loading' | 'characters' | 'register' | 'delete'

const today = () => new Date(Date.now() - new Date().getTimezoneOffset() * 60000).toISOString().slice(0, 10)
const EMPTY_FORM = () => ({ firstname: '', lastname: '', nationality: '', gender: '', date: today() })
const money = new Intl.NumberFormat('en-US')

debugData([
  { action: 'ui', toggle: true, nChar: 4, delay: 300, enableDeleteButton: true, customNationality: false, countries: ['Austria', 'Brazil', 'Germany', 'Turkey', 'United States'], translations: {} },
  {
    action: 'setupCharacters', delay: 1200,
    characters: [
      { cid: 1, citizenid: 'ABC12345', job: { label: 'Police Officer' }, money: { cash: 1250, bank: 48210 }, charinfo: { firstname: 'Jack', lastname: 'Miller' } },
      { cid: 2, citizenid: 'DEF67890', job: { label: 'Unemployed' }, money: { cash: 80, bank: 5400 }, charinfo: { firstname: 'Mia', lastname: 'Torres' } },
    ],
  },
])

const field = 'mt-1 h-10 w-full rounded-uq border border-g5 bg-g6 px-3 text-[0.95rem] text-paper outline-none focus:border-brand'
const label = 'mt-4 block text-[0.72rem] uppercase tracking-[0.1em] text-g3'

export function Multicharacter() {
  const [screen, setScreen] = useState<Screen>('none')
  const [, setTr] = useState<Record<string, string>>({})
  const trRef = useRef<Record<string, string>>({})
  const [loadingText, setLoadingText] = useState('')
  const [slots, setSlots] = useState(0)
  const [chars, setChars] = useState<Record<number, Character>>({})
  const [selected, setSelected] = useState(-1)
  const [allowDelete, setAllowDelete] = useState(false)
  const [countries, setCountries] = useState<string[]>([])
  const [customNationality, setCustomNationality] = useState(false)
  const [form, setForm] = useState(EMPTY_FORM)
  const [error, setError] = useState('')
  const timers = useRef<{ interval?: ReturnType<typeof setInterval>; timeouts: ReturnType<typeof setTimeout>[] }>({ timeouts: [] })
  const errorTimer = useRef<ReturnType<typeof setTimeout>>()

  const t = (key: string, params?: Record<string, string>) => {
    let text = trRef.current[key] || FALLBACKS[key] || key
    if (params) for (const k of Object.keys(params)) text = text.replace(`{${k}}`, params[k])
    return text
  }

  const clearTimers = useCallback(() => {
    clearInterval(timers.current.interval)
    timers.current.timeouts.forEach(clearTimeout)
    timers.current = { timeouts: [] }
  }, [])
  const later = (fn: () => void, ms: number) => { timers.current.timeouts.push(setTimeout(fn, ms)) }
  useEffect(() => () => { clearTimers(); clearTimeout(errorTimer.current) }, [clearTimers])

  useNuiMessage('ui', (m: any) => {
    clearTimers()
    trRef.current = m.translations || {}
    setTr(trRef.current)
    setCountries(Array.isArray(m.countries) ? m.countries : [])
    setCustomNationality(!!m.customNationality)
    setSlots(Number(m.nChar) || 0)
    setAllowDelete(!!m.enableDeleteButton)
    setSelected(-1)
    setScreen('none')

    if (!m.toggle) return
    setScreen('loading')
    setLoadingText(t('retrieving_playerdata'))
    let progress = 0
    timers.current.interval = setInterval(() => {
      progress++
      if (progress === 3) setLoadingText(t('validating_playerdata'))
      if (progress === 4) setLoadingText(t('retrieving_characters'))
      if (progress === 6) setLoadingText(t('validating_characters'))
    }, 500)
    later(() => {
      fetchNui('setupCharacters')
      later(() => {
        clearInterval(timers.current.interval)
        setScreen('characters')
        fetchNui('removeBlur')
      }, 2000)
    }, 2000)
  })

  useNuiMessage('setupCharacters', (m: any) => {
    const next: Record<number, Character> = {}
    for (const c of m.characters ?? []) next[c.cid] = c
    setChars(next)
  })

  const openRegister = (idx: number) => {
    setSelected(idx)
    setForm(EMPTY_FORM())
    setError('')
    setScreen('register')
  }

  const clickSlot = (idx: number) => {
    setSelected(idx)
    const c = chars[idx]
    if (c) {
      fetchNui('cDataPed', { cData: c })
    } else {
      fetchNui('cDataPed', {})
      openRegister(idx)
    }
  }

  const play = () => {
    const c = chars[selected]
    if (!c) return
    fetchNui('selectCharacter', { cData: c })
    later(() => setScreen('none'), 500)
  }

  const confirmDelete = () => {
    const c = chars[selected]
    if (!c) return
    setScreen('none')
    fetchNui('removeCharacter', { citizenid: c.citizenid })
    later(() => setScreen('characters'), 500)
  }

  const create = (e: React.FormEvent) => {
    e.preventDefault()
    const result = validateCharacter(form)
    if (!result.isValid) {
      setError(t(result.message, { field: t(result.field) }))
      clearTimeout(errorTimer.current)
      errorTimer.current = setTimeout(() => setError(''), 5000)
      return
    }
    setScreen('none')
    fetchNui('createNewCharacter', {
      firstname: form.firstname, lastname: form.lastname, nationality: form.nationality,
      birthdate: form.date, gender: form.gender, cid: selected,
    })
    later(() => setScreen('none'), 500)
  }

  const set = (k: keyof ReturnType<typeof EMPTY_FORM>) => (e: React.ChangeEvent<HTMLInputElement | HTMLSelectElement>) =>
    setForm((f) => ({ ...f, [k]: e.target.value }))

  if (screen === 'none') return null

  if (screen === 'loading') {
    return (
      <div className="fixed inset-0 flex flex-col items-center justify-center gap-4">
        <div className="h-12 w-12 animate-spin rounded-full border-4 border-g5 border-t-brand" />
        <p className="display text-[1.2rem] tracking-[0.08em] text-paper">{loadingText}</p>
      </div>
    )
  }

  if (screen === 'delete') {
    return (
      <div className="fixed left-1/2 top-1/2 w-[26rem] -translate-x-1/2 -translate-y-1/2 rounded-uq border border-g5 bg-g7/95 p-6 text-center" style={{ animation: 'uq-rise .2s ease-out both' }}>
        <p className="text-[1rem] text-paper">{t('deletechar_description')}</p>
        <div className="mt-5 flex gap-3">
          <button type="button" onClick={confirmDelete} className="display h-11 flex-1 rounded-uq bg-err text-[1.05rem] tracking-[0.08em] text-paper hover:opacity-90">{t('confirm')}</button>
          <button type="button" onClick={() => setScreen('characters')} className="display h-11 flex-1 rounded-uq border border-g5 bg-g6 text-[1.05rem] tracking-[0.08em] text-paper hover:border-brand">{t('cancel')}</button>
        </div>
      </div>
    )
  }

  if (screen === 'register') {
    return (
      <form onSubmit={create} className="fixed right-[8vw] top-1/2 w-[24rem] -translate-y-1/2 rounded-uq border border-g5 bg-g7/95" style={{ animation: 'uq-rise .2s ease-out both' }}>
        <div className="flex items-center justify-between border-b border-g5 border-l-[3px] border-l-brand px-5 py-4">
          <div className="display text-[1.35rem] text-paper">{t('chardel_header')}</div>
          <button type="button" onClick={() => setScreen('characters')} className="text-g3 hover:text-paper" aria-label={t('cancel')}><i className="fas fa-xmark" /></button>
        </div>

        <div className="px-5 pb-5">
          <label className={label} htmlFor="firstname">{t('firstname')}</label>
          <input id="firstname" className={field} value={form.firstname} onChange={set('firstname')} autoComplete="off" />

          <label className={label} htmlFor="lastname">{t('lastname')}</label>
          <input id="lastname" className={field} value={form.lastname} onChange={set('lastname')} autoComplete="off" />

          <label className={label} htmlFor="nationality">{t('nationality')}</label>
          {customNationality ? (
            <input id="nationality" className={field} value={form.nationality} onChange={set('nationality')} autoComplete="off" />
          ) : (
            <select id="nationality" className={field} value={form.nationality} onChange={set('nationality')}>
              <option value="" />
              {countries.map((c) => <option key={c} value={c}>{c}</option>)}
            </select>
          )}

          <label className={label} htmlFor="gender">{t('gender')}</label>
          <select id="gender" className={field} value={form.gender} onChange={set('gender')}>
            <option value="" />
            <option value={t('male')}>{t('male')}</option>
            <option value={t('female')}>{t('female')}</option>
          </select>

          <label className={label} htmlFor="birthdate">{t('birthdate')}</label>
          <input id="birthdate" type="date" min="1900-01-01" max={today()} className={field} style={{ colorScheme: 'dark' }} value={form.date} onChange={set('date')} />

          {error && (
            <div className="mt-4 rounded-uq border border-err/50 bg-err/10 px-3 py-2 text-[0.85rem] text-err">
              <div className="font-semibold">{t('ran_into_issue')}</div>
              <div className="mt-0.5 text-paper">{error}</div>
            </div>
          )}

          <button type="submit" className="display mt-5 h-11 w-full rounded-uq bg-brand text-[1.1rem] tracking-[0.08em] text-on hover:bg-brand2">{t('create_button')}</button>
        </div>
      </form>
    )
  }

  return (
    <div className="uq-scroll fixed left-[6vw] top-1/2 flex max-h-[90vh] w-[21rem] -translate-y-1/2 flex-col gap-3 overflow-y-auto py-1" style={{ animation: 'uq-rise .2s ease-out both' }}>
      {Array.from({ length: slots }, (_, i) => i + 1).map((idx) => {
        const c = chars[idx]
        const active = selected === idx
        return (
          <div
            key={idx}
            data-slot={idx}
            onClick={() => clickSlot(idx)}
            className={`cursor-pointer rounded-uq border bg-g7/95 transition-colors ${active ? 'border-brand' : 'border-g5 hover:border-g4'}`}
          >
            {c ? (
              <div className="p-4">
                <div className="flex items-start justify-between gap-3">
                  <div className="display min-w-0 truncate text-[1.35rem] text-paper">{c.charinfo?.firstname} {c.charinfo?.lastname}</div>
                  {active && (
                    <div className="flex shrink-0 gap-2">
                      <button type="button" onClick={(e) => { e.stopPropagation(); play() }} className="flex h-8 w-8 items-center justify-center rounded-uq bg-brand text-on hover:bg-brand2" aria-label="Play"><i className="fas fa-play text-[0.8rem]" /></button>
                      {allowDelete && (
                        <button type="button" onClick={(e) => { e.stopPropagation(); setScreen('delete') }} className="flex h-8 w-8 items-center justify-center rounded-uq bg-g6 text-err hover:bg-err hover:text-paper" aria-label="Delete"><i className="fas fa-trash text-[0.8rem]" /></button>
                      )}
                    </div>
                  )}
                </div>
                <div className="mt-3 grid grid-cols-[1.25rem_1fr] items-center gap-x-2 gap-y-1.5 text-[0.85rem] text-g2">
                  <i className="fas fa-briefcase text-g3" /><span>{c.job?.label}</span>
                  <i className="fas fa-money-bill text-g3" /><span>${money.format(c.money?.cash ?? 0)}</span>
                  <i className="fas fa-wallet text-g3" /><span>${money.format(c.money?.bank ?? 0)}</span>
                </div>
              </div>
            ) : (
              <div className="flex h-20 items-center justify-center text-g3 hover:text-brand"><i className="fas fa-plus text-[1.4rem]" /></div>
            )}
          </div>
        )
      })}
    </div>
  )
}
