import { useEffect, useRef, useState } from 'react'
import { debugData, useNuiEvent } from '../kit/useNui'

interface StartData {
  label: string; duration: number; canCancel: boolean
  cancelKey: string; cancelText: string; cancelledText: string
}
type Phase = 'idle' | 'run' | 'done' | 'cancel' | 'out'

debugData([
  { action: 'uq-progress:start', delay: 400, data: { label: 'Repairing engine', duration: 6000, canCancel: true, cancelKey: 'X', cancelText: 'Cancel', cancelledText: 'Cancelled' } },
  { action: 'uq-progress:end', delay: 6500, data: { cancelled: false } },
])

export function ProgressBar() {
  const [s, setS] = useState<StartData | null>(null)
  const [phase, setPhase] = useState<Phase>('idle')
  const [session, setSession] = useState(0)
  const pct = useRef<HTMLSpanElement>(null)
  const left = useRef<HTMLSpanElement>(null)
  const timers = useRef<number[]>([])

  const clearTimers = () => { timers.current.forEach(clearTimeout); timers.current = [] }

  useNuiEvent<StartData>('uq-progress:start', d => {
    clearTimers()
    setS(d); setSession(n => n + 1); setPhase('run')
  })

  useNuiEvent<{ cancelled: boolean }>('uq-progress:end', d => {
    if (!d.cancelled && pct.current) pct.current.textContent = '100%'
    setPhase(d.cancelled ? 'cancel' : 'done')
    clearTimers()
    timers.current.push(window.setTimeout(() => setPhase('out'), d.cancelled ? 700 : 250))
    timers.current.push(window.setTimeout(() => { setPhase('idle'); setS(null) }, d.cancelled ? 950 : 500))
  })

  // yüzde ve kalan süre: React render'ı yok, doğrudan DOM
  useEffect(() => {
    if (!s || phase !== 'run') return
    const t0 = performance.now()
    let raf = 0, last = -1
    const tick = () => {
      const p = Math.min(1, (performance.now() - t0) / s.duration)
      const v = Math.floor(p * 100)
      if (v !== last) {
        last = v
        if (pct.current) pct.current.textContent = `${v}%`
        if (left.current) left.current.textContent = `${((s.duration * (1 - p)) / 1000).toFixed(1)}s`
      }
      if (p < 1) raf = requestAnimationFrame(tick)
    }
    raf = requestAnimationFrame(tick)
    return () => cancelAnimationFrame(raf)
  }, [s, session, phase])

  if (!s || phase === 'idle') return null
  const cancelled = phase === 'cancel'

  return (
    <div
      className={`fixed bottom-[9vh] left-1/2 w-[26rem] -translate-x-1/2 transition-opacity duration-200 ${phase === 'out' ? 'opacity-0' : 'opacity-100'}`}
      style={{ animation: 'uq-rise .24s ease-out both' }}
    >
      <div className="rounded-uq border border-g5 bg-g7/95 px-4 py-3">
        <div className="flex items-baseline justify-between gap-4">
          <span className="display truncate text-[1.35rem] text-paper">{s.label}</span>
          <span ref={pct} className="display tabular-nums text-[1.35rem] text-brand">0%</span>
        </div>

        <div className="mt-2 h-[3px] w-full overflow-hidden bg-g5">
          <div
            key={session}
            className={`h-full w-full origin-left ${cancelled ? 'bg-err' : 'bg-brand'}`}
            style={{ animation: `uq-fill ${s.duration}ms linear forwards`, animationPlayState: cancelled ? 'paused' : 'running' }}
          />
        </div>

        <div className="mt-2 flex items-center justify-between">
          <span ref={left} className="lbl tabular-nums">{(s.duration / 1000).toFixed(1)}s</span>
          {cancelled
            ? <span className="lbl text-err">{s.cancelledText}</span>
            : s.canCancel && <span className="lbl">[{s.cancelKey}] {s.cancelText}</span>}
        </div>
      </div>
    </div>
  )
}
