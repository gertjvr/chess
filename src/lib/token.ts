const key = (gameId: string) => `chess:token:${gameId}`

export function saveToken(gameId: string, token: string) {
  localStorage.setItem(key(gameId), token)
}

export function tokenFor(gameId: string): string {
  const existing = localStorage.getItem(key(gameId))
  if (existing) return existing
  const token = crypto.randomUUID()
  saveToken(gameId, token)
  return token
}
