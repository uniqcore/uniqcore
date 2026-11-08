export function Switch({ on, onClick, label }: { on: boolean; onClick: () => void; label: string }) {
  return (
    <button type="button" role="switch" aria-checked={on} aria-label={label} onClick={onClick}
      className={`relative h-[1.3rem] w-[2.4rem] shrink-0 rounded-full border transition-colors ${on ? 'border-brand bg-brand' : 'border-g4 bg-g5'}`}>
      <span className={`absolute left-[0.15rem] top-[0.15rem] h-[0.85rem] w-[0.85rem] rounded-full transition-transform duration-150 ${on ? 'translate-x-[1.1rem] bg-ink' : 'bg-g3'}`} />
    </button>
  )
}
