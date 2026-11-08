import type { ReactNode } from 'react'

interface RingProps {
  /** 0..100 */
  value: number
  color: string
  /** rem */
  size: number
  /** degrees of the arc: 360 = full ring, 270 = speedometer style gap at the bottom */
  sweep?: number
  thickness?: number
  children?: ReactNode
  className?: string
}

const R = 15.9155 // circumference = 100, so dasharray values are percentages

export function Ring({ value, color, size, sweep = 360, thickness = 3.4, children, className = '' }: RingProps) {
  const frac = sweep / 360
  const v = Math.max(0, Math.min(100, Number.isFinite(value) ? value : 0))
  const start = sweep >= 360 ? -90 : 90 + (360 - sweep) / 2
  const cap = sweep >= 360 ? 'butt' : 'round'
  return (
    <div className={`relative shrink-0 ${className}`} style={{ width: `${size}rem`, height: `${size}rem` }}>
      <svg viewBox="0 0 36 36" className="absolute inset-0 h-full w-full" style={{ transform: `rotate(${start}deg)` }}>
        <circle cx="18" cy="18" r={R} fill="none" stroke={color} strokeOpacity={0.22} strokeWidth={thickness}
          strokeLinecap={cap} pathLength={100} strokeDasharray={`${100 * frac} 100`} />
        <circle cx="18" cy="18" r={R} fill="none" stroke={color} strokeWidth={thickness}
          strokeLinecap={cap} pathLength={100} strokeDasharray={`${v * frac} 100`} />
      </svg>
      <div className="absolute inset-[11%] flex items-center justify-center rounded-full bg-g7/90 text-center">{children}</div>
    </div>
  )
}
