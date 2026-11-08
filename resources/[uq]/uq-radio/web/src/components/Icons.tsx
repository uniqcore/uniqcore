const base = { width: '1em', height: '1em', viewBox: '0 0 24 24', fill: 'none', stroke: 'currentColor', strokeWidth: 2.4, strokeLinecap: 'round', strokeLinejoin: 'round' } as const

export const Plus = () => <svg {...base}><path d="M12 5v14M5 12h14" /></svg>
export const Minus = () => <svg {...base}><path d="M5 12h14" /></svg>
export const Power = () => <svg {...base}><path d="M12 3v9" /><path d="M6.3 6.6a8 8 0 1 0 11.4 0" /></svg>
export const Join = () => <svg {...base}><path d="M5 12.5l4.5 4.5L19 7.5" /></svg>
export const Leave = () => <svg {...base}><path d="M6 6l12 12M18 6L6 18" /></svg>
export const VolDown = () => <svg {...base}><path d="M4 9.5h3.5L12 6v12l-4.5-3.5H4z" /><path d="M16 10.5a3 3 0 0 1 0 3" /></svg>
export const VolUp = () => <svg {...base}><path d="M4 9.5h3.5L12 6v12l-4.5-3.5H4z" /><path d="M16 9a4.5 4.5 0 0 1 0 6" /><path d="M18.5 6.5a8 8 0 0 1 0 11" /></svg>
