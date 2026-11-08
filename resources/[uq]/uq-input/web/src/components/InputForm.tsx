import { FormEvent, useCallback, useEffect, useRef, useState } from 'react'
import { debugData, fetchNui, useEscClose, useNuiEvent } from '@uq/kit'

/*
 * Lua contract (client.lua) - unchanged:
 *   OPEN_MENU  { data = { header, submitText, inputs[] } }   show the form (NUI focus is given by Lua)
 *   CLOSE_MENU                                               hide the form
 *   SET_STYLE  { data = 'default' }                          legacy (custom css files), ignored: the look follows the uq-ui theme
 * NUI callbacks: buttonSubmit { data = { [name] = value } } and closeMenu.
 * Result format is the same as before: every value is a string; checkbox groups return one "true"/"false" entry per option value.
 */

interface Option { value: string; text: string; checked?: boolean }
interface Input {
  type?: string
  text?: string
  name: string
  isRequired?: boolean | string
  default?: string | number
  options?: Option[]
}
interface FormData { header?: string; submitText?: string; inputs: Input[] }
type Values = Record<string, string>

debugData([
  {
    action: 'OPEN_MENU', delay: 400,
    data: {
      header: 'Issue bill', submitText: 'Bill',
      inputs: [
        { type: 'text', text: 'Citizen ID (#)', name: 'citizenid', isRequired: true },
        { type: 'number', text: 'Bill price ($)', name: 'billprice' },
        { type: 'radio', text: 'Bill type', name: 'billtype', options: [{ value: 'bill', text: 'Bill' }, { value: 'cash', text: 'Cash' }, { value: 'bank', text: 'Bank' }] },
        { type: 'checkbox', text: 'Include tax?', name: 'taxincl', options: [{ value: 'gst', text: '10%' }, { value: 'business', text: '35%', checked: true }] },
        { type: 'select', text: 'Reason', name: 'reason', options: [{ value: 'none', text: 'None' }, { value: 'speeding', text: 'Speeding' }] },
      ],
    },
  },
])

const required = (i: Input) => i.isRequired === true || i.isRequired === 'true'
const str = (v: unknown) => (v === undefined || v === null ? '' : String(v))

/** Initial result values, same rules as the old UI. */
function initialValues(inputs: Input[]): Values {
  const v: Values = {}
  for (const i of inputs) {
    switch (i.type ?? 'text') {
      case 'text': case 'password': case 'number': v[i.name] = str(i.default); break
      case 'color': v[i.name] = i.default ? str(i.default) : '#ffffff'; break
      case 'radio': {
        const o = i.options ?? []
        v[i.name] = i.default !== undefined && o.some(x => x.value == i.default) ? str(i.default) : str(o[0]?.value)
        break
      }
      case 'select': {
        const o = i.options ?? []
        v[i.name] = str((o.find(x => x.value == i.default) ?? o[0])?.value)
        break
      }
      case 'checkbox': for (const o of i.options ?? []) v[o.value] = o.checked ? 'true' : 'false'; break
    }
  }
  return v
}

const field = 'h-10 w-full rounded-uq border border-g5 bg-g6 px-3 text-[0.9rem] text-paper outline-none placeholder:text-g3 focus:border-brand'
const accent = { accentColor: 'rgb(var(--brand))' }

export function InputForm() {
  const [form, setForm] = useState<FormData | null>(null)
  const [values, setValues] = useState<Values>({})
  const root = useRef<HTMLFormElement>(null)

  const close = useCallback(() => { setForm(null); setValues({}) }, [])
  const cancel = useCallback(() => { close(); fetchNui('closeMenu') }, [close])

  useNuiEvent<FormData>('OPEN_MENU', d => {
    if (!d || !Array.isArray(d.inputs)) return
    setForm(d); setValues(initialValues(d.inputs))
  })
  useNuiEvent('CLOSE_MENU', close)
  useNuiEvent('SET_STYLE', () => {})
  useEscClose(cancel, !!form)

  useEffect(() => {
    if (form) root.current?.querySelector<HTMLElement>('input:not([type=radio]):not([type=checkbox]), select')?.focus()
  }, [form])

  if (!form) return null

  const set = (name: string, value: string) => setValues(v => ({ ...v, [name]: value }))
  const submit = (e: FormEvent) => { e.preventDefault(); const data = values; close(); fetchNui('buttonSubmit', { data }) }

  return (
    <div className="fixed inset-0 flex items-center justify-center bg-black/40">
      <form
        ref={root}
        onSubmit={submit}
        className="uq-scroll max-h-[82vh] w-[26rem] overflow-y-auto rounded-uq border border-g5 bg-g7/95"
        style={{ animation: 'uq-rise .2s ease-out both' }}
      >
        <div className="border-b border-g5 border-l-[3px] border-l-brand px-5 py-4">
          <div className="display truncate text-[1.5rem] text-paper">{form.header ?? 'Form Title'}</div>
        </div>

        <div className="flex flex-col gap-4 px-5 py-4">
          {form.inputs.map((i, idx) => {
            const type = i.type ?? 'text'
            const options = i.options ?? []

            if (type === 'text' || type === 'password' || type === 'number') {
              return (
                <label key={idx} className="block">
                  <span className="lbl mb-1.5 block">{i.text}</span>
                  <input
                    className={field} type={type} name={i.name} placeholder={i.text} required={required(i)}
                    step={type === 'number' ? 'any' : undefined} autoComplete="off"
                    value={values[i.name] ?? ''} onChange={e => set(i.name, e.target.value)}
                  />
                </label>
              )
            }

            if (type === 'color') {
              return (
                <label key={idx} className="block">
                  <span className="lbl mb-1.5 block">{i.text}</span>
                  <input
                    className={`${field} cursor-pointer p-1`} type="color" name={i.name} required={required(i)}
                    value={values[i.name] ?? '#ffffff'} onChange={e => set(i.name, e.target.value)}
                  />
                </label>
              )
            }

            if (type === 'select') {
              return (
                <label key={idx} className="block">
                  <span className="lbl mb-1.5 block">{i.text}</span>
                  <select className={field} name={i.name} title={i.text} value={values[i.name] ?? ''} onChange={e => set(i.name, e.target.value)}>
                    {options.map((o, k) => <option key={k} value={o.value}>{o.text}</option>)}
                  </select>
                </label>
              )
            }

            if (type === 'radio' || type === 'checkbox') {
              return (
                <fieldset key={idx} className="m-0 min-w-0 border-0 p-0">
                  <legend className="lbl mb-1.5 p-0">{i.text}</legend>
                  <div className="flex flex-wrap gap-2">
                    {options.map((o, k) => {
                      const on = type === 'radio' ? values[i.name] === str(o.value) : values[o.value] === 'true'
                      return (
                        <label
                          key={k}
                          className={`flex h-9 cursor-pointer items-center gap-2 rounded-uq border px-3 text-[0.85rem] ${on ? 'border-brand bg-g6 text-paper' : 'border-g5 text-g2 hover:border-g4'}`}
                        >
                          <input
                            type={type} name={i.name} value={o.value} checked={on} style={accent}
                            onChange={e => (type === 'radio' ? set(i.name, o.value) : set(o.value, e.target.checked ? 'true' : 'false'))}
                          />
                          {o.text}
                        </label>
                      )
                    })}
                  </div>
                </fieldset>
              )
            }

            return <div key={idx} className="lbl">{i.text}</div> // unknown type: plain label like before
          })}
        </div>

        <div className="flex items-center justify-between gap-4 border-t border-g5 px-5 py-3">
          <span className="lbl">[ESC] Cancel</span>
          <button type="submit" className="display h-10 rounded-uq bg-brand px-6 text-[1.05rem] tracking-[0.06em] text-on hover:bg-brand2">
            {form.submitText || 'Submit'}
          </button>
        </div>
      </form>
    </div>
  )
}
