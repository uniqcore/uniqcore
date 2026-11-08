import { useCallback, useState } from 'react'
import { debugData, fetchNui, useEscClose, useNuiEvent } from '@uq/kit'

/*
 * Lua contract (client.lua) - unchanged:
 *   OPEN_MENU   { data = items[] }   show the menu (NUI focus is given by Lua)
 *   SHOW_HEADER { data = items[] }   show the menu without focus (Alt gives focus, command playerFocus)
 *   CLOSE_MENU                       hide the menu
 * NUI callbacks: clickedButton (1-based index into the ORIGINAL items array, hidden items count) and closeMenu.
 */

interface Item {
  header?: string
  txt?: string
  text?: string
  icon?: string
  image?: string
  isMenuHeader?: boolean
  disabled?: boolean
  hidden?: boolean
  params?: unknown
}

debugData([
  {
    action: 'OPEN_MENU', delay: 400,
    data: [
      { header: 'Mechanic Shop', txt: 'Pick a service', isMenuHeader: true },
      { header: 'Repair engine', txt: 'Restores engine health', icon: 'fas fa-wrench', params: {} },
      { header: 'Paint job', txt: 'Respray the whole vehicle', icon: 'fas fa-fill-drip', params: {} },
      { header: 'Hidden option', hidden: true, params: {} },
      { header: 'Tow vehicle', txt: 'No tow truck available', icon: 'fas fa-truck-pickup', disabled: true, params: {} },
      { header: 'Close', icon: 'fas fa-xmark', params: {} },
    ],
  },
])

/** header / txt may contain a few inline tags (old menus used them); everything else is escaped. */
const ALLOWED = /&lt;(\/?)(b|i|strong|em|br)\s*\/?&gt;/gi
const rich = (v?: string) => {
  if (!v) return ''
  const escaped = String(v).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
  return escaped.replace(ALLOWED, (_m, close, tag) => (tag.toLowerCase() === 'br' ? '<br>' : `<${close}${tag}>`))
}

const isImage = (icon: string) => /\/|\.(png|jpe?g|webp|gif|svg)$/i.test(icon)

function Icon({ icon }: { icon: string }) {
  const [broken, setBroken] = useState(false)
  if (broken) return null
  if (isImage(icon)) return <img src={icon} alt="" className="h-full w-full object-contain" onError={() => setBroken(true)} />
  return <i className={`${icon} text-[1.05rem]`} />
}

export function Menu() {
  const [items, setItems] = useState<Item[] | null>(null)
  const [hover, setHover] = useState<string | null>(null)

  const show = useCallback((d: Item[] | Record<string, Item>) => {
    const list = Array.isArray(d) ? d : Object.values(d ?? {})
    setItems(list.length ? list : null)
    setHover(null)
  }, [])

  const close = useCallback(() => { setItems(null); setHover(null) }, [])
  const cancel = useCallback(() => { close(); fetchNui('closeMenu') }, [close])

  useNuiEvent('OPEN_MENU', show)
  useNuiEvent('SHOW_HEADER', show)
  useNuiEvent('CLOSE_MENU', close)
  useEscClose(cancel, !!items)

  if (!items) return null

  const click = (index: number) => { close(); fetchNui('clickedButton', index + 1) }

  return (
    <div className="fixed right-[14vw] top-[16vh] flex items-start gap-3" style={{ animation: 'uq-rise .2s ease-out both' }}>
      {hover && (
        <div className="w-[16rem] overflow-hidden rounded-uq border border-g5 bg-g7/95">
          <img src={hover} alt="" className="block h-auto w-full object-cover" />
        </div>
      )}

      <div className="uq-scroll max-h-[70vh] w-[22rem] overflow-y-auto rounded-uq border border-g5 bg-g7/95">
        {items.map((item, index) => {
          if (item.hidden) return null
          const text = item.txt || item.text
          const title = (
            <>
              <div className={item.isMenuHeader ? 'display truncate text-[1.35rem] text-paper' : 'text-[0.95rem] font-semibold leading-tight text-paper'}
                dangerouslySetInnerHTML={{ __html: rich(item.header) }} />
              {text && <div className="mt-1 text-[0.8rem] leading-snug text-g3" dangerouslySetInnerHTML={{ __html: rich(text) }} />}
            </>
          )

          if (item.isMenuHeader) {
            return (
              <div key={index} className="flex items-center gap-3 border-b border-g5 border-l-[3px] border-l-brand px-4 py-3">
                {item.icon && <span className="flex h-9 w-9 shrink-0 items-center justify-center text-brand"><Icon icon={item.icon} /></span>}
                <div className="min-w-0 flex-1">{title}</div>
              </div>
            )
          }

          const disabled = !!item.disabled
          return (
            <button
              key={index}
              type="button"
              disabled={disabled}
              onClick={() => click(index)}
              onMouseEnter={() => setHover(item.image || null)}
              onMouseLeave={() => setHover(null)}
              className={`group flex w-full items-center gap-3 border-b border-g6 border-l-[3px] border-l-transparent px-4 py-2.5 text-left transition-colors last:border-b-0 ${
                disabled ? 'cursor-not-allowed opacity-40' : 'cursor-pointer hover:border-l-brand hover:bg-g6'
              }`}
            >
              {item.icon && (
                <span className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-uq bg-g6 text-g2 ${disabled ? '' : 'group-hover:bg-brand group-hover:text-on'}`}>
                  <Icon icon={item.icon} />
                </span>
              )}
              <div className="min-w-0 flex-1">{title}</div>
            </button>
          )
        })}
      </div>
    </div>
  )
}
