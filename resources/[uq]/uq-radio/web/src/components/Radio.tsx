import { useCallback, useEffect, useRef, useState } from 'react'
import type { ReactNode } from 'react'
import { fetchNui } from '@uq/kit'
import { Join, Leave, Minus, Plus, Power, VolDown, VolUp } from './Icons'

const MAX_CHANNEL = 500 // Config.MaxFrequency in config.lua
const SLIDE_IN_MS = 250
const SLIDE_OUT_MS = 400

interface JoinResult { canaccess: boolean; channel: number }

function IconButton({ label, onClick, children, className = '' }: { label: string; onClick: () => void; children: ReactNode; className?: string }) {
  return (
    <button
      type="button"
      title={label}
      aria-label={label}
      onClick={onClick}
      className={`flex h-[2.6rem] items-center justify-center rounded-uq border border-g5 bg-g6 text-[1.25rem] text-g1 transition-colors duration-100 hover:border-brand hover:text-brand active:scale-95 ${className}`}
    >
      {children}
    </button>
  )
}

export function Radio() {
  const [mounted, setMounted] = useState(false) // in the DOM (stays until the slide down is over)
  const [shown, setShown] = useState(false)     // slid up
  const [channel, setChannel] = useState('')
  const hideTimer = useRef<number>()
  const inputRef = useRef<HTMLInputElement>(null)

  // Lua: SendNUIMessage({ type = 'open' }) / SendNUIMessage({ type = 'close' })
  useEffect(() => {
    const listener = (e: MessageEvent<{ type?: string }>) => {
      if (e.data?.type === 'open') {
        window.clearTimeout(hideTimer.current)
        setMounted(true)
        requestAnimationFrame(() => requestAnimationFrame(() => {
          setShown(true)
          window.setTimeout(() => inputRef.current?.focus(), SLIDE_IN_MS)
        }))
      } else if (e.data?.type === 'close') {
        setShown(false)
        window.clearTimeout(hideTimer.current)
        hideTimer.current = window.setTimeout(() => setMounted(false), SLIDE_OUT_MS)
      }
    }
    window.addEventListener('message', listener)
    return () => { window.removeEventListener('message', listener); window.clearTimeout(hideTimer.current) }
  }, [])

  const apply = useCallback((res?: JoinResult) => {
    if (res?.canaccess) setChannel(String(res.channel))
  }, [])

  // the Lua code rounds and range-checks the channel, an empty field would make it error, so it is never sent
  const hasChannel = channel.trim() !== '' && !Number.isNaN(Number(channel))

  const join = useCallback(() => {
    if (!hasChannel) return
    fetchNui<JoinResult>('joinRadio', { channel }, { canaccess: true, channel: Number(channel) }).then(apply)
  }, [channel, hasChannel, apply])

  const leave = () => { fetchNui('leaveRadio') }
  const volumeUp = () => { fetchNui('volumeUp', { channel }) }
  const volumeDown = () => { fetchNui('volumeDown', { channel }) }
  const poweredOff = () => { fetchNui('poweredOff', { channel }) }
  const nextChannel = () => { fetchNui<JoinResult>('increaseradiochannel', { channel }, { canaccess: true, channel: (Number(channel) || 0) + 1 }).then(apply) }
  const prevChannel = () => { fetchNui<JoinResult>('decreaseradiochannel', { channel }, { canaccess: true, channel: Math.max(1, (Number(channel) || 2) - 1) }).then(apply) }

  // Esc closes (Lua toggles the radio and answers with type = 'close'), Enter joins
  useEffect(() => {
    if (!shown) return
    const onKeyUp = (e: KeyboardEvent) => {
      if (e.key === 'Escape') fetchNui('escape')
      else if (e.key === 'Enter') join()
    }
    window.addEventListener('keyup', onKeyUp)
    return () => window.removeEventListener('keyup', onKeyUp)
  }, [shown, join])

  if (!mounted) return null

  return (
    <div
      className="fixed bottom-[6vh] right-[15vh] w-[15rem] rounded-uq border border-g5 bg-g7/95 p-4"
      style={{
        transform: shown ? 'translateY(0)' : 'translateY(120vh)',
        transition: `transform ${shown ? SLIDE_IN_MS : SLIDE_OUT_MS}ms ease-out`,
      }}
    >
      <div className="flex items-center justify-between">
        <div className="display text-[1.5rem] text-brand">Radio</div>
        <IconButton label="Power off" onClick={poweredOff} className="w-[2.6rem] hover:border-err hover:text-err">
          <Power />
        </IconButton>
      </div>

      <div className="lbl mt-4">Channel</div>
      <div className="mt-1 flex items-stretch gap-2">
        <IconButton label="Previous channel" onClick={prevChannel} className="w-[2.6rem] shrink-0"><Minus /></IconButton>
        <input
          ref={inputRef}
          type="number"
          inputMode="decimal"
          step="any"
          min={1}
          max={MAX_CHANNEL}
          placeholder={`1-${MAX_CHANNEL}`}
          value={channel}
          onChange={(e) => setChannel(e.target.value)}
          className="display h-[2.6rem] w-full min-w-0 rounded-uq border border-g5 bg-g6 text-center text-[1.5rem] text-paper placeholder:text-g4 focus:border-brand focus:outline-none [appearance:textfield] [&::-webkit-inner-spin-button]:appearance-none [&::-webkit-outer-spin-button]:appearance-none"
        />
        <IconButton label="Next channel" onClick={nextChannel} className="w-[2.6rem] shrink-0"><Plus /></IconButton>
      </div>

      <div className="mt-3 grid grid-cols-2 gap-2">
        <button
          type="button"
          onClick={join}
          disabled={!hasChannel}
          className="display flex h-[2.6rem] items-center justify-center gap-2 rounded-uq bg-brand text-[1.1rem] tracking-[0.06em] text-on transition-colors duration-100 hover:bg-brand2 active:scale-95 disabled:opacity-40 disabled:hover:bg-brand"
        >
          <Join /> Join
        </button>
        <button
          type="button"
          onClick={leave}
          className="display flex h-[2.6rem] items-center justify-center gap-2 rounded-uq border border-g5 bg-g6 text-[1.1rem] tracking-[0.06em] text-g1 transition-colors duration-100 hover:border-err hover:text-err active:scale-95"
        >
          <Leave /> Leave
        </button>
      </div>

      <div className="lbl mt-4">Volume</div>
      <div className="mt-1 grid grid-cols-2 gap-2">
        <IconButton label="Volume down" onClick={volumeDown}><VolDown /></IconButton>
        <IconButton label="Volume up" onClick={volumeUp}><VolUp /></IconButton>
      </div>

      <div className="lbl mt-4 flex justify-between normal-case tracking-[0.08em] text-g4">
        <span>Enter · join</span>
        <span>Esc · close</span>
      </div>
    </div>
  )
}
