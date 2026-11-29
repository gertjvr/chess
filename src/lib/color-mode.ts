import { getPreferences, subscribePreferences, type ColorMode } from '@/lib/preferences'

const prefersDark = matchMedia('(prefers-color-scheme: dark)')

const IS_DARK: Record<ColorMode, () => boolean> = {
  light: () => false,
  dark: () => true,
  system: () => prefersDark.matches,
}

function apply() {
  const dark = IS_DARK[getPreferences().colorMode]()
  document.documentElement.classList.toggle('dark', dark)
  document.querySelector('meta[name="theme-color"]')?.setAttribute('content', dark ? '#0a0a0a' : '#ffffff')
}

export function syncColorMode() {
  apply()
  subscribePreferences(apply)
  prefersDark.addEventListener('change', apply)
}
