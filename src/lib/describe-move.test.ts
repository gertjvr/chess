import { Chess } from 'chess.js'
import { describe, expect, it } from 'vitest'
import { describeMove } from './describe-move'

function describeAll(moves: string[], fen?: string): string[] {
  const chess = new Chess(fen)
  return moves.map((san) => describeMove(chess.move(san)))
}

describe('describeMove', () => {
  it('names the piece, origin and destination of a quiet move', () => {
    expect(describeAll(['e4', 'Nf6'])).toEqual(['Pawn e2 to e4', 'Knight g8 to f6'])
  })

  it('names the captured piece', () => {
    expect(describeAll(['e4', 'd5', 'exd5']).at(-1)).toBe('Pawn e4 takes pawn on d5')
  })

  it('announces check and checkmate', () => {
    expect(describeAll(['f3', 'e5', 'g4', 'Qh4#']).at(-1)).toBe('Queen d8 to h4, checkmate')
    expect(describeAll(['e4', 'f5', 'Qh5+']).at(-1)).toBe('Queen d1 to h5, check')
  })

  it('spells out castling', () => {
    expect(describeAll(['O-O'], 'r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1')).toEqual(['Castled kingside'])
    expect(describeAll(['O-O-O'], 'r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1')).toEqual(['Castled queenside'])
  })

  it('spells out promotion and en passant', () => {
    expect(describeAll(['a8=Q'], '4k3/P7/8/8/8/8/8/4K3 w - - 0 1')).toEqual(['Pawn a7 to a8, becomes queen, check'])
    expect(describeAll(['exd6'], '4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1')).toEqual([
      'Pawn e5 takes pawn on d6 (en passant)',
    ])
  })
})
