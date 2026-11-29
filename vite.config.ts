import { cloudflare } from '@cloudflare/vite-plugin'
import tailwindcss from '@tailwindcss/vite'
import react from '@vitejs/plugin-react'
import { fileURLToPath } from 'node:url'
import { defineConfig, type Plugin } from 'vite'
import { applyColorMode } from './src/lib/apply-color-mode'
import { PREFERENCES_KEY } from './src/lib/preferences'

function colorModeBeforePaint(): Plugin {
  const savedMode = `JSON.parse(localStorage.getItem(${JSON.stringify(PREFERENCES_KEY)})).colorMode`
  return {
    name: 'color-mode-before-paint',
    transformIndexHtml: () => [
      {
        tag: 'script',
        injectTo: 'head',
        children: `var mode;try{mode=${savedMode}}catch(e){}(${applyColorMode.toString()})(mode)`,
      },
    ],
  }
}

export default defineConfig({
  plugins: [react(), tailwindcss(), cloudflare(), colorModeBeforePaint()],
  resolve: {
    alias: { '@': fileURLToPath(new URL('./src', import.meta.url)) },
  },
})
