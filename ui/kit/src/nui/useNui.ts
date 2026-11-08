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

/**
 * For scripts whose Lua sends the fields next to `action` instead of inside `data`:
 *   SendNUIMessage({ action = 'UPDATE_RACE_INFO', racers = 3, prizepool = 900 })
 * The handler receives the whole message. Use this when porting a legacy UI so the Lua side stays untouched.
 */
export function useNuiMessage<T extends { action: string } = { action: string; [key: string]: any }>(
  action: string,
  handler: (message: T) => void,
) {
  const saved = useRef(handler)
  useEffect(() => { saved.current = handler }, [handler])
  useEffect(() => {
    const listener = (e: MessageEvent<T>) => {
      if (e.data?.action === action) saved.current(e.data)
    }
    window.addEventListener('message', listener)
    return () => window.removeEventListener('message', listener)
  }, [action])
}

/**
 * For scripts whose Lua tags the message with `response` instead of `action` (qb-target style):
 *   SendNUIMessage({ response = 'foundTarget', data = icon, options = list })
 * The handler receives the whole message.
 */
export function useNuiResponse<T extends { response: string } = { response: string; [key: string]: any }>(
  response: string,
  handler: (message: T) => void,
) {
  const saved = useRef(handler)
  useEffect(() => { saved.current = handler }, [handler])
  useEffect(() => {
    const listener = (e: MessageEvent<T>) => {
      if (e.data?.response === response) saved.current(e.data)
    }
    window.addEventListener('message', listener)
    return () => window.removeEventListener('message', listener)
  }, [response])
}

/**
 * For legacy scripts whose Lua tags the message with `type` (qb-radio / qb-policejob style):
 *   SendNUIMessage({ type = 'heliscan', scanvalue = 40 })
 * The handler receives the whole message.
 */
export function useNuiType<T extends { type: string } = { type: string; [key: string]: any }>(
  type: string,
  handler: (message: T) => void,
) {
  const saved = useRef(handler)
  useEffect(() => { saved.current = handler }, [handler])
  useEffect(() => {
    const listener = (e: MessageEvent<T>) => {
      if (e.data?.type === type) saved.current(e.data)
    }
    window.addEventListener('message', listener)
    return () => window.removeEventListener('message', listener)
  }, [type])
}

/** Browser-only (npm run dev): fake NUI messages so you can build without the game. Flat messages work too (`action` or `response` tagged). */
export function debugData(events: Array<{ action?: string; response?: string; data?: any; delay?: number; [key: string]: any }>) {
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
