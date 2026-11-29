const ID_ALPHABET = 'abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789'
const ID_LENGTH = 10

export function newGameId(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(ID_LENGTH))
  return Array.from(bytes, (b) => ID_ALPHABET[b % ID_ALPHABET.length]).join('')
}

export function room(env: Env, id: string) {
  return env.GAME_ROOM.get(env.GAME_ROOM.idFromName(id))
}
