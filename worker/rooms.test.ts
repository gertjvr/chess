import { describe, expect, it } from 'vitest'
import type { GameRecord } from '../src/shared/game'
import { createRoom } from './rooms'

function fakeEnv(taken: (id: string) => boolean) {
  const stored: GameRecord[] = []
  const GAME_ROOM = {
    idFromName: (id: string) => id,
    get: (id: string) => ({
      init: async (record: GameRecord) => {
        if (taken(id)) return false
        stored.push(record)
        return true
      },
    }),
  }
  return { env: { GAME_ROOM } as unknown as Env, stored }
}

const build = (id: string) => ({ id }) as GameRecord

describe('createRoom', () => {
  it('stores a record built for the id it returns', async () => {
    const { env, stored } = fakeEnv(() => false)
    const id = await createRoom(env, build)
    expect(id).toMatch(/^[A-Za-z0-9]{10}$/)
    expect(stored).toEqual([{ id }])
  })

  it('tries a fresh id when the first one is taken', async () => {
    let calls = 0
    const { env, stored } = fakeEnv(() => calls++ === 0)
    const id = await createRoom(env, build)
    expect(stored).toEqual([{ id }])
    expect(calls).toBe(2)
  })

  it('gives up when every id is taken', async () => {
    const { env } = fakeEnv(() => true)
    await expect(createRoom(env, build)).rejects.toThrow('No free game id')
  })
})
