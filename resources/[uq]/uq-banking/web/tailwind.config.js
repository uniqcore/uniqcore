import preset from '../../../../ui/kit/tailwind.preset.js'

/** @type {import('tailwindcss').Config} */
export default {
  presets: [preset],
  content: ['./index.html', './src/**/*.{ts,tsx}', '../../../../ui/kit/src/**/*.{ts,tsx}'],
}
