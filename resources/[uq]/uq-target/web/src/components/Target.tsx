import { useEffect, useRef, useState } from 'react'
import { debugData, fetchNui, useNuiResponse } from '@uq/kit'

/*
 * Lua contract (client.lua) - unchanged, messages are tagged with `response` (not `action`):
 *   openTarget                                        targeting started: show the eye
 *   foundTarget { data = eyeIcon, options = list }    looking at a valid target: green eye + the options
 *   validTarget { data = list }                       cursor is active (EnableNUI): the options can be clicked
 *   leftTarget                                        target lost: back to the plain eye, options cleared
 *   closeTarget                                       targeting ended: hide everything
 * NUI callbacks: selectTarget (the 1-based option number as a string), closeTarget (Esc / Backspace), leftTarget (right click outside the list).
 */

interface RawOption { icon?: string; label?: string }
type RawList = Array<RawOption | null> | Record<string, RawOption | null> | null | undefined
interface Option { id: number; icon?: string; label: string }

const DEFAULT_ICON = 'fas fa-eye'

debugData([
  { response: 'openTarget', delay: 300 },
  {
    response: 'foundTarget', delay: 900, data: 'fas fa-eye',
    options: [
      { icon: 'fas fa-gas-pump', label: 'Refuel vehicle' },
      { icon: 'fas fa-key', label: 'Lock vehicle' },
      { icon: 'fas fa-box-open', label: 'Open trunk' },
    ],
  },
])

/** Same numbering as before: the key of the entry + 1 is what `selectTarget` receives. */
function toOptions(list: RawList): Option[] {
  return Object.entries(list ?? {})
    .filter((e): e is [string, RawOption] => e[1] !== null && e[1] !== undefined)
    .map(([key, o]) => ({ id: Number(key) + 1, icon: o.icon, label: String(o.label ?? '') }))
}

export function Target() {
  const [visible, setVisible] = useState(false)
  const [icon, setIcon] = useState(DEFAULT_ICON)
  const [found, setFound] = useState(false)
  const [options, setOptions] = useState<Option[]>([])
  const label = useRef<HTMLDivElement>(null)
  const alive = useRef(false)
  alive.current = visible

  useNuiResponse('openTarget', () => { setVisible(true); setIcon(DEFAULT_ICON); setFound(false); setOptions([]) })
  useNuiResponse('closeTarget', () => { setVisible(false); setOptions([]) })
  useNuiResponse<{ response: string; data?: string; options?: RawList }>('foundTarget', m => {
    if (m.data) setIcon(m.data)
    setFound(true)
    setOptions(toOptions(m.options))
  })
  useNuiResponse<{ response: string; data?: RawList }>('validTarget', m => setOptions(toOptions(m.data)))
  useNuiResponse('leftTarget', () => { setOptions([]); setIcon(DEFAULT_ICON); setFound(false) })

  useEffect(() => {
    const onMouseDown = (e: MouseEvent) => {
      if (!alive.current) return
      if (e.button === 2 && !label.current?.contains(e.target as Node)) {
        setOptions([]); setIcon(DEFAULT_ICON); setFound(false)
        fetchNui('leftTarget')
      }
    }
    const onKeyDown = (e: KeyboardEvent) => {
      if (!alive.current) return
      if (e.key === 'Escape' || e.key === 'Backspace') {
        setVisible(false); setOptions([])
        fetchNui('closeTarget')
      }
    }
    window.addEventListener('mousedown', onMouseDown)
    window.addEventListener('keydown', onKeyDown)
    return () => { window.removeEventListener('mousedown', onMouseDown); window.removeEventListener('keydown', onKeyDown) }
  }, [])

  if (!visible) return null

  const select = (id: number) => { setVisible(false); setOptions([]); fetchNui('selectTarget', String(id)) }

  return (
    <div className="fixed flex items-start" style={{ left: 'calc(50% - 0.75rem)', top: 'calc(50% - 0.75rem)' }}>
      <div className="flex h-6 w-6 shrink-0 items-center justify-center">
        <i
          className={`${icon} text-[1.35rem] transition-colors duration-300 ${found ? 'text-brand' : 'text-paper'}`}
          style={{ filter: 'drop-shadow(0 2px 4px rgb(0 0 0 / .6))' }}
        />
      </div>

      <div ref={label} className="ml-3 flex flex-col gap-[0.2rem]">
        {options.map(o => (
          <button
            key={o.id}
            type="button"
            onClick={e => e.button === 0 && select(o.id)}
            className="group flex items-center gap-2.5 whitespace-nowrap rounded-uq border border-g5 border-l-[3px] border-l-transparent bg-g7/95 py-1.5 pl-2.5 pr-3.5 text-left transition-transform duration-200 hover:translate-x-1.5 hover:border-l-brand"
          >
            {o.icon && <i className={`${o.icon} w-4 text-center text-[0.85rem] text-brand`} />}
            <span className="text-[0.85rem] font-semibold text-paper">{o.label}</span>
          </button>
        ))}
      </div>
    </div>
  )
}
