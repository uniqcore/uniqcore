import { useEffect, useRef, useState } from 'react'
import { debugData } from '@uq/kit'
import { Background } from './components/Background'
import { Keybinds } from './components/Keybinds'
import { Switch } from './components/Switch'
import { Tips } from './components/Tips'
import { BACKGROUND, DOWNLOAD, LOGO, MUSIC, MUSIC_VOLUME, SETTINGS } from './lib/content'
import { useLoadProgress } from './lib/useLoadProgress'

// browser preview only (npm run dev): fake cfx loadscreen events
debugData([
  { eventName: 'startInitFunctionOrder', count: 100, delay: 300 },
  { eventName: 'initFunctionInvoking', idx: 42, delay: 600 },
])

const iconBtn = 'flex h-[2.6rem] w-[2.6rem] items-center justify-center rounded-uq border border-g4 bg-g7/80 text-g1 hover:border-brand hover:text-brand'

export default function App() {
  const progress = useLoadProgress()
  const audio = useRef<HTMLAudioElement>(null)
  const [audioOn, setAudioOn] = useState(true)
  const [autoplay, setAutoplay] = useState(true)
  const [videoOn, setVideoOn] = useState(true)
  const [showDownload, setShowDownload] = useState(true)
  const [showSettings, setShowSettings] = useState(false)

  useEffect(() => {
    const a = audio.current
    if (!a) return
    a.volume = MUSIC_VOLUME
    if (audioOn) a.play().catch(() => { /* autoplay can be blocked outside the game */ })
    else a.pause()
  }, [audioOn])

  const settingRow = (label: string, caption: string, on: boolean, set: (v: boolean) => void) => (
    <div className="flex items-start justify-between gap-[1rem] py-[0.55rem]">
      <div>
        <div className="text-[0.95rem] text-g1">{label}</div>
        <div className="text-[0.75rem] leading-snug text-g3">{caption}</div>
      </div>
      <Switch on={on} label={label} onClick={() => set(!on)} />
    </div>
  )

  return (
    <>
      <audio ref={audio} src={MUSIC} loop autoPlay />
      <Background videoPlaying={videoOn} />
      <Tips autoplay={autoplay} />
      <Keybinds autoplay={autoplay} />

      {showDownload && (
        <div className="fixed bottom-[7.5rem] left-1/2 w-[26rem] animate-[uq-rise_0.2s_ease-out] rounded-uq border border-g5 bg-g7/90 p-[1.2rem]">
          <div className="display text-[1.3rem]">{DOWNLOAD.title}</div>
          <p className="mt-[0.6rem] whitespace-pre-wrap text-[0.85rem] leading-relaxed text-g2">{DOWNLOAD.text}</p>
          <button type="button" onClick={() => setShowDownload(false)} className="lbl mt-[0.8rem] hover:text-brand">Hide details</button>
        </div>
      )}

      {showSettings && (
        <div className="fixed right-[3rem] top-[22rem] w-[20rem] animate-[uq-rise_0.2s_ease-out] rounded-uq border border-g5 bg-g7/90 p-[1.2rem]">
          <div className="flex items-center justify-between">
            <div className="display text-[1.3rem]">{SETTINGS.title}</div>
            <button type="button" aria-label="Close" onClick={() => setShowSettings(false)} className="text-g3 hover:text-brand"><i className="fa-solid fa-xmark" /></button>
          </div>
          {settingRow('Audio track', SETTINGS.audio, audioOn, setAudioOn)}
          {settingRow('Autoplay tips', SETTINGS.autoplay, autoplay, setAutoplay)}
          {BACKGROUND === 'video' && settingRow('Play video', SETTINGS.video, videoOn, setVideoOn)}
        </div>
      )}

      <div className="fixed inset-x-[3rem] bottom-[2.8rem] flex items-center gap-[1.4rem]">
        <img src={LOGO} alt="" draggable={false} className="h-[3.4rem] w-auto" />
        <div className="flex-1" />
        <button type="button" aria-label="Download details" onClick={() => setShowDownload(v => !v)} className={iconBtn}><i className="fa-solid fa-cloud-arrow-down" /></button>
        <div className="flex w-[26rem] items-center gap-[0.9rem]">
          <div className="h-[0.5rem] flex-1 overflow-hidden rounded-full bg-g5">
            <div className="h-full origin-left rounded-full bg-brand transition-transform duration-300 ease-out" style={{ transform: `scaleX(${progress})` }} />
          </div>
          <div className="display w-[3.2rem] text-right text-[1.2rem] tabular-nums">{Math.round(progress * 100)}%</div>
        </div>
        <button type="button" aria-label="Settings" onClick={() => setShowSettings(v => !v)} className={iconBtn}><i className="fa-solid fa-sliders" /></button>
      </div>
    </>
  )
}
