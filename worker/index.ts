import type { Color } from '../src/shared/game'
import { CreateGameBody } from '../src/shared/protocol'

export { GameRoom } from './game-room'

const ID_ALPHABET = 'abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789'
const ID_LENGTH = 10
const WS_PATH = /^\/api\/games\/([A-Za-z0-9]{10})\/ws$/

function newGameId(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(ID_LENGTH))
  return Array.from(bytes, (b) => ID_ALPHABET[b % ID_ALPHABET.length]).join('')
}

function room(env: Env, id: string) {
  return env.GAME_ROOM.get(env.GAME_ROOM.idFromName(id))
}

async function createGame(request: Request, env: Env): Promise<Response> {
  const body = CreateGameBody.safeParse(await request.json().catch(() => undefined))
  if (!body.success) return Response.json({ error: 'bad-request' }, { status: 400 })
  const color: Color = body.data.color === 'random' ? (Math.random() < 0.5 ? 'w' : 'b') : body.data.color
  const id = newGameId()
  if (!(await room(env, id).init(id, body.data.token, color))) {
    return Response.json({ error: 'id-collision' }, { status: 503 })
  }
  return Response.json({ id }, { status: 201 })
}

export default {
  async fetch(request, env) {
    const { pathname } = new URL(request.url)
    if (pathname === '/api/games' && request.method === 'POST') return createGame(request, env)
    const ws = WS_PATH.exec(pathname)
    if (ws?.[1] && request.method === 'GET') return room(env, ws[1]).fetch(request)
    return Response.json({ error: 'not-found' }, { status: 404 })
  },
} satisfies ExportedHandler<Env>
