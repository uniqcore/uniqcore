import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import { fileURLToPath } from 'node:url'

// This folder lives at resources/[uq]/<script>/web, so the repo root is 4 levels up.
const repoRoot = fileURLToPath(new URL('../../../../', import.meta.url))

export default defineConfig({
  plugins: [react()],
  base: './',
  resolve: {
    alias: { '@uq/kit': `${repoRoot}ui/kit/src` },
    // the shared kit lives outside this project: make sure these resolve from here (one copy)
    dedupe: ['react', 'react-dom', '@fontsource/barlow', '@fontsource/barlow-condensed'],
  },
  server: { fs: { allow: [repoRoot] } },
  build: {
    outDir: '../html',
    emptyOutDir: true,
    target: 'chrome103', // F8 > nui_devtools > navigator.userAgent to check the CEF version
    cssTarget: 'chrome103',
    rollupOptions: {
      output: {
        entryFileNames: 'app.js',
        assetFileNames: (info) => (info.name?.endsWith('.css') ? 'app.css' : '[name]-[hash][extname]'),
      },
    },
  },
})
