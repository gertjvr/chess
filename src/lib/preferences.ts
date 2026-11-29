import { useSyncExternalStore } from 'react'
import { z } from 'zod'

export const BOARD_THEME_IDS = ['classic', 'futuristic', 'caveman', 'medieval'] as const
export type BoardThemeId = (typeof BOARD_THEME_IDS)[number]

export const COLOR_MODES = ['system', 'light', 'dark'] as const
export type ColorMode = (typeof COLOR_MODES)[number]

export type Preferences = { boardTheme: BoardThemeId; colorMode: ColorMode }

export const PREFERENCES_KEY = 'chess:preferences'

const DEFAULTS: Preferences = { boardTheme: 'classic', colorMode: 'system' }

const schema = z.object({
  boardTheme: z.enum(BOARD_THEME_IDS).catch(DEFAULTS.boardTheme),
  colorMode: z.enum(COLOR_MODES).catch(DEFAULTS.colorMode),
})

function load(): Preferences {
  try {
    const raw = localStorage.getItem(PREFERENCES_KEY)
    return raw === null ? DEFAULTS : schema.parse(JSON.parse(raw))
  } catch {
    return DEFAULTS
  }
}

let current: Preferences | undefined
const listeners = new Set<() => void>()

function notify() {
  for (const listener of listeners) listener()
}

function onStorage(event: StorageEvent) {
  if (event.key !== PREFERENCES_KEY && event.key !== null) return
  current = load()
  notify()
}

export function getPreferences(): Preferences {
  return (current ??= load())
}

export function setPreferences(patch: Partial<Preferences>) {
  current = { ...getPreferences(), ...patch }
  try {
    localStorage.setItem(PREFERENCES_KEY, JSON.stringify(current))
  } catch {
    // Private mode or a full quota still gets the choice for this page's lifetime.
  }
  notify()
}

export function subscribePreferences(listener: () => void) {
  if (listeners.size === 0) window.addEventListener('storage', onStorage)
  listeners.add(listener)
  return () => {
    listeners.delete(listener)
    if (listeners.size === 0) window.removeEventListener('storage', onStorage)
  }
}

export function usePreferences(): [Preferences, typeof setPreferences] {
  return [useSyncExternalStore(subscribePreferences, getPreferences), setPreferences]
}
