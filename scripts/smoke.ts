import type { Square } from 'chess.js'
import assert from 'node:assert/strict'
import { randomUUID } from 'node:crypto'
import { loadPosition } from '../src/shared/game'
import type { ClientMsg, PublicGameView, ServerMsg } from '../src/shared/protocol'

const BASE = process.argv[2] ?? process.env.BASE_URL ?? 'http://localhost:5173'
const WS_BASE = BASE.replace(/^http/, 'ws')

type Client = {
  send: (msg: ClientMsg) => void
  next: (predicate: (msg: ServerMsg) => boolean) => Promise<ServerMsg>
  close: () => void
}

function connect(id: string, token: string): Promise<Client> {
  const ws = new WebSocket(`${WS_BASE}/api/games/${id}/ws`)
  const inbox: ServerMsg[] = []
  const waiters: Array<() => void> = []
  ws.addEventListener('message', (event) => {
    inbox.push(JSON.parse(String(event.data)) as ServerMsg)
    waiters.splice(0).forEach((wake) => wake())
  })
  const client: Client = {
    send: (msg) => ws.send(JSON.stringify(msg)),
    next: async (predicate) => {
      const deadline = Date.now() + 5000
      for (;;) {
        const index = inbox.findIndex(predicate)
        if (index !== -1) return inbox.splice(0, index + 1).at(-1)!
        assert.ok(Date.now() < deadline, `timed out waiting for message on ${token}`)
        await new Promise<void>((wake) => {
          waiters.push(wake)
          setTimeout(wake, 250)
        })
      }
    },
    close: () => ws.close(),
  }
  return new Promise((resolve, reject) => {
    ws.addEventListener('open', () => {
      client.send({ type: 'join', token })
      resolve(client)
    })
    ws.addEventListener('error', () => reject(new Error(`WebSocket failed for ${token}`)))
  })
}

const isState = (msg: ServerMsg): msg is Extract<ServerMsg, { type: 'state' }> => msg.type === 'state'
const stateWhere = (predicate: (view: PublicGameView) => boolean) => (msg: ServerMsg) =>
  isState(msg) && predicate(msg.view)

async function view(client: Client, predicate: (view: PublicGameView) => boolean): Promise<PublicGameView> {
  const msg = await client.next(stateWhere(predicate))
  assert.ok(isState(msg))
  return msg.view
}

// Node's fetch refuses an Upgrade header, so probe with a plain GET. The room checks
// storage before the upgrade, so an unknown id is 404 and a live one is 426.
const missing = await fetch(`${BASE}/api/games/zzzzzzzzzz/ws`)
assert.equal(missing.status, 404, 'unknown game id returns 404')
await assert.rejects(connect('zzzzzzzzzz', randomUUID()), 'WebSocket to unknown game fails')
console.log('ok unknown game id -> 404, WebSocket refused')

const whiteToken = randomUUID()
const blackToken = randomUUID()
const created = await fetch(`${BASE}/api/games`, {
  method: 'POST',
  headers: { 'content-type': 'application/json' },
  body: JSON.stringify({ color: 'w', token: whiteToken }),
})
assert.equal(created.status, 201, 'create game returns 201')
const { id } = (await created.json()) as { id: string }
assert.match(id, /^[A-Za-z0-9]{10}$/, 'game id is 10 url-safe chars')
assert.equal((await fetch(`${BASE}/api/games/${id}/ws`)).status, 426, 'live game expects an upgrade')
console.log(`ok created game ${id}`)

const white = await connect(id, whiteToken)
const waiting = await view(white, () => true)
assert.deepEqual(waiting.status, { kind: 'waiting' }, 'game waits for an opponent')
assert.equal(waiting.you, 'w')
assert.ok(!('seats' in waiting), 'view never exposes seat tokens')
console.log('ok white joined, status waiting')

const black = await connect(id, blackToken)
await view(black, (v) => v.status.kind === 'active' && v.you === 'b')
await view(white, (v) => v.status.kind === 'active' && v.connected.b)
console.log('ok black joined, both see active with black connected')

white.send({ type: 'move', from: 'e7', to: 'e5' })
assert.deepEqual(await white.next((m) => m.type === 'error'), { type: 'error', code: 'illegal-move' })
black.send({ type: 'move', from: 'e7', to: 'e5' })
assert.deepEqual(await black.next((m) => m.type === 'error'), { type: 'error', code: 'not-your-turn' })
console.log('ok server rejects illegal and out-of-turn moves')

const foolsMate: Array<[Client, Square, Square]> = [
  [white, 'f2', 'f3'],
  [black, 'e7', 'e5'],
  [white, 'g2', 'g4'],
  [black, 'd8', 'h4'],
]
let whiteFinal = waiting
for (const [index, [client, from, to]] of foolsMate.entries()) {
  client.send({ type: 'move', from, to })
  whiteFinal = await view(white, (v) => loadPosition(v.pgn).history().length === index + 1)
}

const over = { kind: 'over', result: '0-1', reason: 'checkmate' }
const blackFinal = await view(black, (v) => v.status.kind === 'over')
assert.deepEqual(whiteFinal.status, over)
assert.deepEqual(blackFinal.status, over)
assert.equal(whiteFinal.you, 'w')
assert.equal(blackFinal.you, 'b')
assert.match(whiteFinal.pgn, /Qh4#/)
console.log(`ok both players see ${JSON.stringify(whiteFinal.status)} with you=w and you=b`)

const spectator = await connect(id, randomUUID())
const spectatorView = await view(spectator, () => true)
assert.equal(spectatorView.you, 'spectator')
assert.deepEqual(spectatorView.status, over)
console.log('ok third token is a spectator and sees the final state')

for (const client of [white, black, spectator]) client.close()
console.log('smoke passed')
