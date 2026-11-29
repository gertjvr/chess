import type { Color, Move, PieceSymbol } from 'chess.js'

export const PIECE_NAME: Record<PieceSymbol, string> = {
  p: 'pawn',
  n: 'knight',
  b: 'bishop',
  r: 'rook',
  q: 'queen',
  k: 'king',
}

export const PIECE_GLYPH: Record<Color, Record<PieceSymbol, string>> = {
  w: { p: '♙', n: '♘', b: '♗', r: '♖', q: '♕', k: '♔' },
  b: { p: '♟', n: '♞', b: '♝', r: '♜', q: '♛', k: '♚' },
}

const capitalize = (word: string) => word.charAt(0).toUpperCase() + word.slice(1)

export function describeMove(move: Move): string {
  const outcome = move.san.endsWith('#') ? ', checkmate' : move.san.endsWith('+') ? ', check' : ''
  if (move.isKingsideCastle()) return `Castled kingside${outcome}`
  if (move.isQueensideCastle()) return `Castled queenside${outcome}`

  const piece = capitalize(PIECE_NAME[move.piece])
  const action = move.captured ? `takes ${PIECE_NAME[move.captured]} on ${move.to}` : `to ${move.to}`
  const promotion = move.promotion ? `, becomes ${PIECE_NAME[move.promotion]}` : ''
  const enPassant = move.isEnPassant() ? ' (en passant)' : ''
  return `${piece} ${move.from} ${action}${enPassant}${promotion}${outcome}`
}
