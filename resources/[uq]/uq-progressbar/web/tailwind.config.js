const c = (v) => `rgb(var(--${v}) / <alpha-value>)`

/** @type {import('tailwindcss').Config} */
export default {
  content: ['./index.html', './src/**/*.{ts,tsx}'],
  theme: {
    extend: {
      colors: {
        ink: c('ink'), paper: c('paper'),
        brand: c('brand'), brand2: c('brand2'), on: c('on'), err: c('err'),
        g1: c('g1'), g2: c('g2'), g3: c('g3'), g4: c('g4'), g5: c('g5'), g6: c('g6'), g7: c('g7'),
      },
      borderRadius: { uq: 'var(--radius)' },
      fontFamily: { display: 'var(--font-display)' },
    },
  },
  corePlugins: { backdropFilter: false },
}
