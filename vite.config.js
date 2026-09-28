import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import electron from 'vite-plugin-electron'
import renderer from 'vite-plugin-electron-renderer'
import { copyFileSync, mkdirSync, watchFile } from 'fs'
import { resolve, dirname } from 'path'
import { fileURLToPath } from 'url'

const __dirname = dirname(fileURLToPath(import.meta.url))
const preloadSrc = resolve(__dirname, 'electron/preload.cjs')
const preloadDest = resolve(__dirname, 'dist-electron/preload.cjs')

/** Prevent @media breakpoints from reflowing the fixed-size Electron canvas. */
function electronMediaGuard() {
  return {
    postcssPlugin: 'electron-media-guard',
    AtRule: {
      media(atRule) {
        atRule.walkRules((rule) => {
          rule.selectors = rule.selectors.map((selector) => {
            if (selector.includes('.is-electron')) return selector
            return `body:not(.is-electron) ${selector}`
          })
        })
      },
    },
  }
}
electronMediaGuard.postcss = true

function copyElectronPreload() {
  const copy = () => {
    try {
      mkdirSync(dirname(preloadDest), { recursive: true })
      copyFileSync(preloadSrc, preloadDest)
    } catch (e) {
      console.warn('Preload copy warning:', e.message)
    }
  }

  return {
    name: 'copy-electron-preload',
    buildStart: copy,
    configureServer() {
      copy()
      watchFile(preloadSrc, { interval: 300 }, copy)
    },
  }
}

// https://vite.dev/config/
export default defineConfig({
  cacheDir: '.vite-new',
  build: {
    emptyOutDir: false,
  },
  css: {
    postcss: {
      plugins: [electronMediaGuard()],
    },
  },
  plugins: [
    react(),
    copyElectronPreload(),
    electron([
      {
        entry: 'electron/main.js',
        vite: {
          build: {
            outDir: 'dist-electron',
            rollupOptions: {
              external: ['music-metadata', 'node-id3']
            }
          }
        }
      },
    ]),
    renderer()
  ],
  base: './', // Important for Electron loading local files
})
