import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import { fileURLToPath } from 'node:url'
import type { Plugin } from 'vite'

// This folder lives at resources/[uq]/<script>/web, so the repo root is 4 levels up.
const repoRoot = fileURLToPath(new URL('../../../../', import.meta.url))

// Font Awesome ships woff2 + ttf; CEF (chrome103) only needs woff2, so the ttf fallbacks are dropped from the build.
const faWoff2Only = (): Plugin => ({
  name: 'fa-woff2-only',
  enforce: 'pre',
  transform(code, id) {
    if (!/@fortawesome[\\/]fontawesome-free[\\/]css[\\/].*\.css$/.test(id)) return null
    return code.replace(/,\s*url\([^)]*\.ttf\)\s*format\(["']truetype["']\)/g, '')
  },
})

export default defineConfig({
  plugins: [react(), faWoff2Only()],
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
