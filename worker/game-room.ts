import { DurableObject } from 'cloudflare:workers'
import {
  applyMove,
  colorOf,
  COLORS,
  createRematch,
  joinGame,
  planRematch,
  resign,
  type Color,
  type GameRecord,
} from '../src/shared/game'
import { ClientMsg, toPublicView, type ErrorCode, type ServerMsg } from '../src/shared/protocol'
import { newGameId, room } from './rooms'

export const GAME_TTL_MS = 3 * 24 * 60 * 60 * 1000

const RECORD_KEY = 'record'

type Attachment = { token: string; color: Color | 'spectator' } | null

export class GameRoom extends DurableObject<Env> {
  async init(record: GameRecord): Promise<boolean> {
    if (await this.load()) return false
    await this.save(record)
    return true
  }

  async fetch(request: Request): Promise<Response> {
    if (!(await this.load())) return new Response('Game not found', { status: 404 })
    if (request.headers.get('Upgrade') !== 'websocket') return new Response('Expected WebSocket', { status: 426 })
    const { 0: client, 1: server } = new WebSocketPair()
    this.ctx.acceptWebSocket(server)
    server.serializeAttachment(null satisfies Attachment)
    return new Response(null, { status: 101, webSocket: client })
  }

  async webSocketMessage(ws: WebSocket, raw: string | ArrayBuffer): Promise<void> {
    const parsed = typeof raw === 'string' ? ClientMsg.safeParse(safeJson(raw)) : null
    if (!parsed?.success) return send(ws, { type: 'error', code: 'bad-message' })
    const record = await this.load()
    if (!record) return ws.close(1001, 'Game expired')
    const msg = parsed.data

    if (msg.type === 'join') {
      const joined = joinGame(record, msg.token).record
      ws.serializeAttachment({ token: msg.token, color: colorOf(joined, msg.token) } satisfies Attachment)
      if (joined !== record) await this.save(joined)
      return this.broadcast(joined)
    }

    const attachment = ws.deserializeAttachment() as Attachment
    if (!attachment) return send(ws, { type: 'error', code: 'not-joined' })
    if (msg.type === 'rematch') return this.rematch(ws, attachment.token)
    const result =
      msg.type === 'move'
        ? applyMove(record, attachment.token, { from: msg.from, to: msg.to, promotion: msg.promotion })
        : resign(record, attachment.token)
    if (!result.ok) return sendError(ws, result.error)
    await this.save(result.record)
    this.broadcast(result.record)
  }

  private rematch(ws: WebSocket, token: string): Promise<void> {
    return this.ctx.blockConcurrencyWhile(() => this.linkRematch(ws, token))
  }

  private async linkRematch(ws: WebSocket, token: string): Promise<void> {
    const record = await this.load()
    if (!record) return ws.close(1001, 'Game expired')
    if (record.rematch) return this.broadcast(record)
    const plan = planRematch(record, token)
    if (!plan.ok) return sendError(ws, plan.error)
    const id = newGameId()
    if (!(await room(this.env, id).init(createRematch(id, plan.seats, Date.now())))) return sendError(ws, 'bad-message')
    const linked = { ...record, rematch: { id, by: plan.by } }
    await this.save(linked)
    this.broadcast(linked)
  }

  async webSocketClose(ws: WebSocket, code: number, reason: string): Promise<void> {
    ws.close(code === 1005 ? 1000 : code, reason)
    const record = await this.load()
    if (record) this.broadcast(record)
  }

  async webSocketError(ws: WebSocket): Promise<void> {
    await this.webSocketClose(ws, 1011, 'WebSocket error')
  }

  async alarm(): Promise<void> {
    for (const ws of this.ctx.getWebSockets()) ws.close(1001, 'Game expired')
    await this.ctx.storage.deleteAll()
  }

  private load(): Promise<GameRecord | undefined> {
    return this.ctx.storage.get<GameRecord>(RECORD_KEY)
  }

  private async save(record: GameRecord): Promise<void> {
    await this.ctx.storage.put(RECORD_KEY, record)
    await this.ctx.storage.setAlarm(Date.now() + GAME_TTL_MS)
  }

  private broadcast(record: GameRecord): void {
    const sockets = this.ctx
      .getWebSockets()
      .filter((ws) => ws.readyState === WebSocket.OPEN)
      .map((ws) => ({ ws, attachment: ws.deserializeAttachment() as Attachment }))
    const connected = Object.fromEntries(
      COLORS.map((c) => [c, sockets.some((s) => s.attachment?.color === c)]),
    ) as Record<Color, boolean>
    for (const { ws, attachment } of sockets) {
      if (attachment) send(ws, { type: 'state', view: toPublicView(record, attachment.color, connected) })
    }
  }
}

function send(ws: WebSocket, msg: ServerMsg): void {
  ws.send(JSON.stringify(msg))
}

function sendError(ws: WebSocket, code: ErrorCode): void {
  send(ws, { type: 'error', code })
}

function safeJson(raw: string): unknown {
  try {
    return JSON.parse(raw)
  } catch {
    return undefined
  }
}
