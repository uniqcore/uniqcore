import { useCallback, useEffect, useState } from 'react'
import { fetchNui, useNuiType } from '@uq/kit'

const NO_RESULT = 'No result'

function FingerprintIcon() {
  return (
    <svg width="1em" height="1em" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={1.6} strokeLinecap="round" strokeLinejoin="round">
      <path d="M12 3a8 8 0 0 0-8 8v1.5" />
      <path d="M20 12.5V11a8 8 0 0 0-3-6.2" />
      <path d="M8 21c-.4-1.5-.5-3-.5-4.5V11a4.5 4.5 0 0 1 9 0v2" />
      <path d="M12 11v3c0 2 .3 4 1 6" />
      <path d="M16.5 15.5c0 2 .3 3.7.8 5" />
      <path d="M4 15.5c0 1.8.2 3.4.6 4.8" />
    </svg>
  )
}

// Lua (client/job.lua): fingerprintOpen / updateFingerprintId, callbacks closeFingerprint / doFingerScan
export function Fingerprint() {
  const [open, setOpen] = useState(false)
  const [result, setResult] = useState(NO_RESULT)

  const close = useCallback(() => {
    setOpen(false)
    fetchNui('closeFingerprint')
  }, [])

  useNuiType('fingerprintOpen', () => { setOpen(true); setResult(NO_RESULT) })
  useNuiType('fingerprintClose', close)
  useNuiType<{ type: string; fingerprintId: string }>('updateFingerprintId', (m) => setResult(String(m.fingerprintId)))

  useEffect(() => {
    if (!open) return
    const onKeyDown = (e: KeyboardEvent) => e.key === 'Escape' && close()
    window.addEventListener('keydown', onKeyDown)
    return () => window.removeEventListener('keydown', onKeyDown)
  }, [open, close])

  return (
    <div
      data-ui="fingerprint"
      className="fixed left-1/2 top-[10vh] w-[22rem] -translate-x-1/2 rounded-uq border border-g5 bg-g7/95 p-5 transition-opacity duration-150"
      style={{ opacity: open ? 1 : 0, pointerEvents: open ? 'auto' : 'none' }}
    >
      <div className="flex items-center justify-between">
        <div className="display text-[1.5rem] text-brand">Fingerprint ID</div>
        <button
          type="button"
          aria-label="Close"
          onClick={close}
          className="flex h-[2.2rem] w-[2.2rem] items-center justify-center rounded-uq border border-g5 bg-g6 text-[1.1rem] text-g1 transition-colors duration-100 hover:border-err hover:text-err"
        >
          ✕
        </button>
      </div>

      <div className="lbl mt-4">Result</div>
      <div className={`display mt-1 flex h-[3.2rem] items-center justify-center rounded-uq border border-g5 bg-g6 text-[1.5rem] ${result === NO_RESULT ? 'text-g3' : 'text-paper'}`}>
        {result}
      </div>

      <button
        type="button"
        onClick={() => fetchNui('doFingerScan')}
        className="display mt-4 flex h-[3.4rem] w-full items-center justify-center gap-3 rounded-uq bg-brand text-[1.25rem] tracking-[0.06em] text-on transition-colors duration-100 hover:bg-brand2 active:scale-95"
      >
        <span className="text-[1.6rem]"><FingerprintIcon /></span> Scan
      </button>

      <div className="lbl mt-3 text-right normal-case tracking-[0.08em] text-g4">Esc · close</div>
    </div>
  )
}
