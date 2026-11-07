import { useEffect } from 'react'
import { fetchNui } from '../nui/fetchNui'
import { useNuiEvent } from '../nui/useNui'

export interface Theme { brand: string; radius: number; condensed: boolean }
const DEFAULT: Theme = { brand: '#00f8b9', radius: 0.35, condensed: true }

type RGB = [number, number, number]

const hexToRgb = (h: string): RGB => {
  const x = h.replace('#', '')
  return [parseInt(x.slice(0, 2), 16), parseInt(x.slice(2, 4), 16), parseInt(x.slice(4, 6), 16)]
}

function rgbToHsl([r, g, b]: RGB): RGB {
  r /= 255; g /= 255; b /= 255
  const max = Math.max(r, g, b), min = Math.min(r, g, b), d = max - min
  const l = (max + min) / 2
  let h = 0, s = 0
  if (d) {
    s = l > 0.5 ? d / (2 - max - min) : d / (max + min)
    h = max === r ? (g - b) / d + (g < b ? 6 : 0) : max === g ? (b - r) / d + 2 : (r - g) / d + 4
    h *= 60
  }
  return [h, s, l]
}

function hslToRgb([h, s, l]: RGB): RGB {
  const f = (n: number) => {
    const k = (n + h / 30) % 12
    const a = s * Math.min(l, 1 - l)
    return Math.round(255 * (l - a * Math.max(-1, Math.min(k - 3, 9 - k, 1))))
  }
  return [f(0), f(8), f(4)]
}

export function applyTheme(t: Partial<Theme>) {
  const theme = { ...DEFAULT, ...t }
  if (!/^#[0-9a-f]{6}$/i.test(theme.brand)) theme.brand = DEFAULT.brand
  const c = hexToRgb(theme.brand)
  const [h, s, l] = rgbToHsl(c)
  const c2 = hslToRgb([(h + 28) % 360, s, Math.min(0.7, l + 0.08)])
  const lum = (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]) / 255
  const root = document.documentElement.style
  root.setProperty('--brand', c.join(' '))
  root.setProperty('--brand2', c2.join(' '))
  root.setProperty('--on', lum > 0.55 ? '12 12 12' : '254 254 254')
  root.setProperty('--radius', `${theme.radius}rem`)
  root.setProperty('--font-display', theme.condensed
    ? "'Barlow Condensed', 'Arial Narrow', sans-serif"
    : "'Barlow', system-ui, sans-serif")
}

/** Her script App.tsx içinde bir kez çağırır; renk/radius/font core'dan (uq-ui) gelir. */
export function useTheme() {
  useEffect(() => {
    fetchNui<Theme>('uq:getTheme', {}, DEFAULT).then(applyTheme).catch(() => applyTheme(DEFAULT))
  }, [])
  useNuiEvent<Theme>('uq:theme', applyTheme)
}
