import { useEffect, useState } from 'react'
import { TIPS, TIP_INTERVAL_MS } from '../lib/content'

export function Tips({ autoplay }: { autoplay: boolean }) {
  const [i, setI] = useState(0)
  useEffect(() => {
    if (!autoplay) return
    const t = window.setInterval(() => setI(p => (p + 1) % TIPS.length), TIP_INTERVAL_MS)
    return () => window.clearInterval(t)
  }, [autoplay])

  return (
    <div className="fixed left-[3rem] top-[2.8rem] w-[30rem]">
      <div className="grid">
        {TIPS.map((t, n) => (
          <div key={n} className={`col-start-1 row-start-1 transition-opacity duration-700 ${n === i ? 'opacity-100' : 'opacity-0'}`}>
            <div className="text-[1.35rem] font-medium leading-snug text-paper [text-shadow:0_0.1rem_0.4rem_rgba(0,0,0,0.6)]">{t.text}</div>
            <div className="mt-[0.5rem] text-[0.9rem] text-g2">{t.credit}</div>
          </div>
        ))}
      </div>
      <div className="mt-[1.1rem] flex gap-[0.4rem]">
        {TIPS.map((_, n) => (
          <button key={n} type="button" aria-label={`Tip ${n + 1}`} onClick={() => setI(n)}
            className={`h-[0.3rem] w-[1.6rem] rounded-full transition-colors ${n === i ? 'bg-brand' : 'bg-g4 hover:bg-g3'}`} />
        ))}
      </div>
    </div>
  )
}
