import { useEffect, useRef } from 'react'

export interface NuiMessage<T = any> { action: string; data: T }

/** Lua: SendNUIMessage({ action = 'xyz', data = {...} }) */
export function useNuiEvent<T = any>(action: string, handler: (data: T) => void) {
  const saved = useRef(handler)
  useEffect(() => { saved.current = handler }, [handler])
  useEffect(() => {
    const listener = (e: MessageEvent<NuiMessage<T>>) => {
      if (e.data?.action === action) saved.current(e.data.data)
    }
    window.addEventListener('message', listener)
    return () => window.removeEventListener('message', listener)
  }, [action])
}

/** Browser-only (npm run dev): fake NUI messages so you can build without the game. */
export function debugData(events: Array<NuiMessage & { delay?: number }>) {
  if (!import.meta.env.DEV || (window as any).invokeNative) return
  events.forEach(ev =>
    setTimeout(() => window.dispatchEvent(new MessageEvent('message', { data: ev })), ev.delay ?? 500))
}

export function useEscClose(onClose: () => void, active = true) {
  useEffect(() => {
    if (!active) return
    const h = (e: KeyboardEvent) => e.key === 'Escape' && onClose()
    window.addEventListener('keydown', h)
    return () => window.removeEventListener('keydown', h)
  }, [onClose, active])
}
