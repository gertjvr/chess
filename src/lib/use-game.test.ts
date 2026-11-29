import { describe, expect, it } from 'vitest'
import type { PublicGameView } from '@/shared/protocol'
import { initialSession, reduceSession, type SessionState } from './use-game'

const view = (pgn: string, overrides: Partial<PublicGameView> = {}): PublicGameView => ({
  id: 'g1',
  createdAt: 0,
  pgn,
  status: { kind: 'active' },
  seated: { w: true, b: true },
  you: 'w',
  connected: { w: true, b: true },
  ...overrides,
})

const received = (state: SessionState, v: PublicGameView) => reduceSession(state, { type: 'received', msg: { type: 'state', view: v } })

const afterMove = () => reduceSession(received(initialSession, view('')), { type: 'moved', fen: 'after-e4' })

describe('reduceSession', () => {
  it('shows our move until the server sends a new position', () => {
    const moved = afterMove()
    expect(moved.unconfirmedMove?.fen).toBe('after-e4')
    expect(received(moved, view('1. e4')).unconfirmedMove).toBeNull()
  })

  it('keeps our move through an update that leaves the position unchanged', () => {
    const update = received(afterMove(), view('', { connected: { w: true, b: false } }))
    expect(update.unconfirmedMove?.fen).toBe('after-e4')
    expect(update.view?.connected.b).toBe(false)
  })

  it('drops our move and shows the error when the server rejects it', () => {
    const rejected = reduceSession(afterMove(), { type: 'received', msg: { type: 'error', code: 'illegal-move' } })
    expect(rejected.unconfirmedMove).toBeNull()
    expect(rejected.error).toBe('illegal-move')
  })

  it('clears the error on the next state', () => {
    const rejected = reduceSession(received(initialSession, view('')), { type: 'received', msg: { type: 'error', code: 'not-your-turn' } })
    expect(received(rejected, view('')).error).toBeNull()
  })

  it('ignores a move before any state has arrived', () => {
    expect(reduceSession(initialSession, { type: 'moved', fen: 'x' })).toBe(initialSession)
  })
})
