import type { GameRecord } from '../src/shared/game'

const ID_ALPHABET = 'abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789'
const ID_LENGTH = 10
const MAX_ID_ATTEMPTS = 3

function newGameId(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(ID_LENGTH))
  return Array.from(bytes, (b) => ID_ALPHABET[b % ID_ALPHABET.length]).join('')
}

export function room(env: Env, id: string) {
  return env.GAME_ROOM.get(env.GAME_ROOM.idFromName(id))
}

export async function createRoom(env: Env, build: (id: string) => GameRecord): Promise<string> {
  for (let attempt = 0; attempt < MAX_ID_ATTEMPTS; attempt++) {
    const id = newGameId()
    if (await room(env, id).init(build(id))) return id
  }
  throw new Error(`No free game id after ${MAX_ID_ATTEMPTS} attempts`)
}
