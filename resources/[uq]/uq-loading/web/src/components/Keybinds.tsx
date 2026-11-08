import { useEffect, useState } from 'react'
import { KEYBINDS_TITLE, KEYBIND_PAGES, TIP_INTERVAL_MS } from '../lib/content'

export function Keybinds({ autoplay }: { autoplay: boolean }) {
  const [page, setPage] = useState(0)
  const n = KEYBIND_PAGES.length
  useEffect(() => {
    if (!autoplay) return
    const t = window.setInterval(() => setPage(p => (p + 1) % n), TIP_INTERVAL_MS)
    return () => window.clearInterval(t)
  }, [autoplay, n])

  const arrow = 'flex h-[1.8rem] w-[1.8rem] items-center justify-center rounded-uq border border-g4 text-g2 hover:border-brand hover:text-brand'
  return (
    <div className="fixed right-[3rem] top-[2.8rem] w-[27rem] rounded-uq border border-g5 bg-g7/85 p-[1.1rem]">
      <div className="flex items-center justify-between">
        <div className="lbl">{KEYBINDS_TITLE}</div>
        <div className="flex gap-[0.4rem]">
          <button type="button" aria-label="Previous" className={arrow} onClick={() => setPage(p => (p + n - 1) % n)}><i className="fa-solid fa-chevron-left text-[0.7rem]" /></button>
          <button type="button" aria-label="Next" className={arrow} onClick={() => setPage(p => (p + 1) % n)}><i className="fa-solid fa-chevron-right text-[0.7rem]" /></button>
        </div>
      </div>
      <div className="mt-[1rem] grid grid-cols-4 gap-x-[0.5rem] gap-y-[1rem]">
        {KEYBIND_PAGES[page].map((k, idx) => (
          <div key={`${page}-${idx}`} className="flex flex-col items-center gap-[0.4rem] animate-[uq-rise_0.25s_ease-out]">
            <div className="flex h-[2.4rem] items-center">
              <img src={`/assets/keybinds/${k.icon}.svg`} alt={k.icon} draggable={false} className={k.wide ? 'h-[1.7rem] w-auto' : 'h-[2.2rem] w-auto'} />
            </div>
            <div className="text-center text-[0.7rem] leading-tight text-g2">{k.label}</div>
          </div>
        ))}
      </div>
      <div className="mt-[0.9rem] flex justify-center gap-[0.35rem]">
        {KEYBIND_PAGES.map((_, i) => (
          <span key={i} className={`h-[0.3rem] w-[1.2rem] rounded-full ${i === page ? 'bg-brand' : 'bg-g4'}`} />
        ))}
      </div>
    </div>
  )
}
