import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

export default defineConfig({
  plugins: [react()],
  base: './',
  build: {
    outDir: '../html',
    emptyOutDir: true,
    target: 'chrome103', // F8 > nui_devtools > navigator.userAgent ile kontrol et
    cssTarget: 'chrome103',
    rollupOptions: {
      output: {
        entryFileNames: 'app.js',
        assetFileNames: (info) => (info.name?.endsWith('.css') ? 'app.css' : '[name]-[hash][extname]'),
      },
    },
  },
})
