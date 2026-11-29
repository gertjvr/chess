import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'

const KEY = 'chess:preferences'

function memoryStorage(initial: Record<string, string> = {}) {
  const data = new Map(Object.entries(initial))
  return {
    getItem: (key: string) => data.get(key) ?? null,
    setItem: (key: string, value: string) => void data.set(key, value),
    removeItem: (key: string) => void data.delete(key),
  }
}

const brokenStorage = {
  getItem: () => {
    throw new Error('denied')
  },
  setItem: () => {
    throw new Error('denied')
  },
}

async function freshPage(storage: object) {
  vi.stubGlobal('localStorage', storage)
  vi.resetModules()
  return import('./preferences')
}

beforeEach(() => {
  vi.stubGlobal('window', new EventTarget())
})

afterEach(() => {
  vi.unstubAllGlobals()
})

describe('preferences', () => {
  it('starts on the classic board and system color mode when nothing is saved', async () => {
    const { getPreferences } = await freshPage(memoryStorage())
    expect(getPreferences()).toEqual({ boardTheme: 'classic', colorMode: 'system' })
  })

  it('falls back to defaults when the saved value is corrupt', async () => {
    const { getPreferences } = await freshPage(memoryStorage({ [KEY]: '{not json' }))
    expect(getPreferences()).toEqual({ boardTheme: 'classic', colorMode: 'system' })
  })

  it('falls back to defaults when storage is unavailable, and still applies changes in memory', async () => {
    const { getPreferences, setPreferences } = await freshPage(brokenStorage)
    expect(getPreferences()).toEqual({ boardTheme: 'classic', colorMode: 'system' })
    setPreferences({ colorMode: 'dark' })
    expect(getPreferences()).toEqual({ boardTheme: 'classic', colorMode: 'dark' })
  })

  it('remembers choices across page loads', async () => {
    const storage = memoryStorage()
    const first = await freshPage(storage)
    first.setPreferences({ boardTheme: 'caveman' })
    first.setPreferences({ colorMode: 'light' })

    const second = await freshPage(storage)
    expect(second.getPreferences()).toEqual({ boardTheme: 'caveman', colorMode: 'light' })
  })

  it('replaces an unknown board theme with classic but keeps a valid color mode', async () => {
    const saved = JSON.stringify({ boardTheme: 'steampunk', colorMode: 'dark' })
    const { getPreferences } = await freshPage(memoryStorage({ [KEY]: saved }))
    expect(getPreferences()).toEqual({ boardTheme: 'classic', colorMode: 'dark' })
  })

  it('picks up a change saved by another tab', async () => {
    const storage = memoryStorage()
    const { getPreferences, subscribePreferences } = await freshPage(storage)
    const listener = vi.fn<() => void>()
    subscribePreferences(listener)
    expect(getPreferences().boardTheme).toBe('classic')

    storage.setItem(KEY, JSON.stringify({ boardTheme: 'futuristic', colorMode: 'system' }))
    window.dispatchEvent(Object.assign(new Event('storage'), { key: KEY }))

    expect(listener).toHaveBeenCalledOnce()
    expect(getPreferences().boardTheme).toBe('futuristic')
  })
})
