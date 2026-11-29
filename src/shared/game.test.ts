import { describe, expect, it } from 'vitest'
import {
  applyMove,
  colorOf,
  createGame,
  createRematch,
  joinGame,
  planRematch,
  resign,
  type GameRecord,
  type MoveInput,
} from './game'

const WHITE = 'token-white'
const BLACK = 'token-black'
const STRANGER = 'token-stranger'

function unwrap(result: { ok: true; record: GameRecord } | { ok: false; error: string }): GameRecord {
  if (!result.ok) throw new Error(`expected ok, got ${result.error}`)
  return result.record
}

function activeGame(): GameRecord {
  return unwrap(joinGame(unwrap(createGame('g1', WHITE, 'w', 1000)), BLACK))
}

function play(record: GameRecord, moves: Array<[string, MoveInput]>): GameRecord {
  return moves.reduce((r, [token, move]) => unwrap(applyMove(r, token, move)), record)
}

const FOOLS_MATE: Array<[string, MoveInput]> = [
  [WHITE, { from: 'f2', to: 'f3' }],
  [BLACK, { from: 'e7', to: 'e5' }],
  [WHITE, { from: 'g2', to: 'g4' }],
  [BLACK, { from: 'd8', to: 'h4' }],
]

describe('createGame', () => {
  it('seats the creator in the chosen color and waits for an opponent', () => {
    const record = unwrap(createGame('g1', BLACK, 'b', 1000))
    expect(record).toMatchObject({ id: 'g1', createdAt: 1000, status: { kind: 'waiting' } })
    expect(colorOf(record, BLACK)).toBe('b')
    expect(colorOf(record, WHITE)).toBe('spectator')
  })
})

describe('joinGame', () => {
  it('fills the open seat and activates the game', () => {
    const record = activeGame()
    expect(record.status).toEqual({ kind: 'active' })
    expect(colorOf(record, WHITE)).toBe('w')
    expect(colorOf(record, BLACK)).toBe('b')
  })

  it('is idempotent for a player who rejoins', () => {
    const waiting = unwrap(createGame('g1', WHITE, 'w', 1000))
    expect(unwrap(joinGame(waiting, WHITE))).toEqual(waiting)
    const active = activeGame()
    expect(unwrap(joinGame(active, BLACK))).toEqual(active)
    expect(unwrap(joinGame(active, WHITE))).toEqual(active)
  })

  it('leaves a third token as a spectator without changing the game', () => {
    const active = activeGame()
    const after = unwrap(joinGame(active, STRANGER))
    expect(after).toEqual(active)
    expect(colorOf(after, STRANGER)).toBe('spectator')
  })
})

describe('applyMove', () => {
  it('rejects moves before an opponent has joined', () => {
    const waiting = unwrap(createGame('g1', WHITE, 'w', 1000))
    expect(applyMove(waiting, WHITE, { from: 'e2', to: 'e4' })).toEqual({ ok: false, error: 'not-started' })
  })

  it('rejects a move out of turn', () => {
    expect(applyMove(activeGame(), BLACK, { from: 'e7', to: 'e5' })).toEqual({ ok: false, error: 'not-your-turn' })
  })

  it('rejects an illegal move', () => {
    expect(applyMove(activeGame(), WHITE, { from: 'e2', to: 'e5' })).toEqual({ ok: false, error: 'illegal-move' })
  })

  it('rejects moving the opponent pieces on your turn', () => {
    expect(applyMove(activeGame(), WHITE, { from: 'e7', to: 'e5' })).toEqual({ ok: false, error: 'illegal-move' })
  })

  it('rejects spectators', () => {
    expect(applyMove(activeGame(), STRANGER, { from: 'e2', to: 'e4' })).toEqual({ ok: false, error: 'not-a-player' })
  })

  it('records a legal move in the PGN and keeps the game active', () => {
    const record = play(activeGame(), [[WHITE, { from: 'e2', to: 'e4' }]])
    expect(record.pgn).toContain('1. e4')
    expect(record.status).toEqual({ kind: 'active' })
  })

  it('ends the game on fool’s mate with a black checkmate win', () => {
    const record = play(activeGame(), FOOLS_MATE)
    expect(record.status).toEqual({ kind: 'over', result: '0-1', reason: 'checkmate' })
    expect(record.pgn).toContain('Qh4#')
  })

  it('rejects moves after the game is over', () => {
    const record = play(activeGame(), FOOLS_MATE)
    expect(applyMove(record, WHITE, { from: 'e2', to: 'e4' })).toEqual({ ok: false, error: 'game-over' })
  })

  it('promotes a pawn to the requested piece', () => {
    const record = play(activeGame(), [
      [WHITE, { from: 'h2', to: 'h4' }],
      [BLACK, { from: 'g7', to: 'g5' }],
      [WHITE, { from: 'h4', to: 'g5' }],
      [BLACK, { from: 'g8', to: 'f6' }],
      [WHITE, { from: 'g5', to: 'g6' }],
      [BLACK, { from: 'f6', to: 'e4' }],
      [WHITE, { from: 'g6', to: 'g7' }],
      [BLACK, { from: 'e4', to: 'd6' }],
      [WHITE, { from: 'g7', to: 'h8', promotion: 'n' }],
    ])
    expect(record.pgn).toContain('gxh8=N')
  })

  it('declares a draw by threefold repetition', () => {
    const shuffle: Array<[string, MoveInput]> = [
      [WHITE, { from: 'g1', to: 'f3' }],
      [BLACK, { from: 'g8', to: 'f6' }],
      [WHITE, { from: 'f3', to: 'g1' }],
      [BLACK, { from: 'f6', to: 'g8' }],
    ]
    const record = play(activeGame(), [...shuffle, ...shuffle])
    expect(record.status).toEqual({ kind: 'over', result: '1/2-1/2', reason: 'threefold' })
  })
})

describe('resign', () => {
  it('awards the game to the opponent', () => {
    expect(unwrap(resign(activeGame(), WHITE)).status).toEqual({ kind: 'over', result: '0-1', reason: 'resign' })
    expect(unwrap(resign(activeGame(), BLACK)).status).toEqual({ kind: 'over', result: '1-0', reason: 'resign' })
  })

  it('rejects spectators and finished games', () => {
    expect(resign(activeGame(), STRANGER)).toEqual({ ok: false, error: 'not-a-player' })
    const over = unwrap(resign(activeGame(), WHITE))
    expect(resign(over, BLACK)).toEqual({ ok: false, error: 'game-over' })
    expect(applyMove(over, WHITE, { from: 'e2', to: 'e4' })).toEqual({ ok: false, error: 'game-over' })
  })
})

describe('rematch', () => {
  it('seats both players in a fresh active game with colors swapped', () => {
    const plan = planRematch(play(activeGame(), FOOLS_MATE), WHITE)
    if (!plan.ok) throw new Error(plan.error)
    expect(plan.by).toBe('w')
    const next = createRematch('g2', plan.seats, 2000)
    expect(next).toMatchObject({ id: 'g2', createdAt: 2000, status: { kind: 'active' } })
    expect(next.rematch).toBeUndefined()
    expect(colorOf(next, WHITE)).toBe('b')
    expect(colorOf(next, BLACK)).toBe('w')
  })

  it('refuses before the game is over and for spectators', () => {
    expect(planRematch(activeGame(), WHITE)).toEqual({ ok: false, error: 'not-finished' })
    expect(planRematch(play(activeGame(), FOOLS_MATE), STRANGER)).toEqual({ ok: false, error: 'not-a-player' })
  })
})
