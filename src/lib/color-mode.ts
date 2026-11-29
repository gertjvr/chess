import { applyColorMode } from '@/lib/apply-color-mode'
import { getPreferences, subscribePreferences } from '@/lib/preferences'

const apply = () => applyColorMode(getPreferences().colorMode)

export function syncColorMode() {
  apply()
  subscribePreferences(apply)
  matchMedia('(prefers-color-scheme: dark)').addEventListener('change', apply)
}
