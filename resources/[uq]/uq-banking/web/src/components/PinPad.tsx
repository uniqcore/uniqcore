import { useState } from 'react'
import { Center, CloseIcon } from './ui'

interface Props {
  /** returns false when the PIN is not accepted */
  onSubmit: (pin: string) => boolean
  onClose: () => void
}

export function PinPad({ onSubmit, onClose }: Props) {
  const [pin, setPin] = useState('')
  const [wrong, setWrong] = useState(false)

  const push = (d: number) => { setWrong(false); setPin(p => (p.length < 8 ? p + d : p)) }
  const submit = () => { if (!onSubmit(pin)) { setWrong(true); setPin('') } }

  return (
    <Center>
    <div
      className="w-[19rem] overflow-hidden rounded-uq border border-g5 bg-g7/95"
      style={{ animation: 'uq-rise .2s ease-out both' }}
    >
      <div className="flex items-center justify-between border-b border-g5 border-l-[3px] border-l-brand px-5 py-4">
        <div className="display text-[1.4rem] text-paper">Enter PIN</div>
        <button type="button" onClick={onClose} className="text-g3 hover:text-paper" aria-label="Close"><CloseIcon /></button>
      </div>

      <div className="p-4">
        <div className={`flex h-12 items-center justify-center rounded-uq border bg-g6 text-[1.6rem] tracking-[0.5em] ${wrong ? 'border-err text-err' : 'border-g5 text-paper'}`}>
          {pin ? '•'.repeat(pin.length) : <span className="text-[0.8rem] tracking-[0.16em] text-g4">{wrong ? 'WRONG PIN' : 'PIN'}</span>}
        </div>

        <div className="mt-3 grid grid-cols-3 gap-2">
          {[1, 2, 3, 4, 5, 6, 7, 8, 9].map(n => (
            <button key={n} type="button" onClick={() => push(n)} className="display h-11 rounded-uq border border-g5 bg-g6 text-[1.3rem] text-paper hover:bg-g5">{n}</button>
          ))}
          <button type="button" onClick={() => setPin('')} className="display h-11 rounded-uq border border-g5 bg-g7 text-[0.95rem] tracking-[0.06em] text-g2 hover:bg-g5">Clear</button>
          <button type="button" onClick={() => push(0)} className="display h-11 rounded-uq border border-g5 bg-g6 text-[1.3rem] text-paper hover:bg-g5">0</button>
          <button type="button" onClick={submit} className="display h-11 rounded-uq bg-brand text-[0.95rem] tracking-[0.06em] text-on hover:bg-brand2">OK</button>
        </div>
      </div>
    </div>
    </Center>
  )
}
