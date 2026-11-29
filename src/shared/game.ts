import { Chess, type Square } from 'chess.js'

export type Color = 'w' | 'b'
export type Seat = { token: string }
export type GameResult = '1-0' | '0-1' | '1/2-1/2'
export type OverReason = 'checkmate' | 'stalemate' | 'threefold' | 'insufficient' | 'fifty-move' | 'resign'
export type GameStatus =
  | { kind: 'waiting' }
  | { kind: 'active' }
  | { kind: 'over'; result: GameResult; reason: OverReason }

export type GameRecord = {
  id: string
  createdAt: number
  pgn: string
  seats: Record<Color, Seat | null>
  status: GameStatus
  rematch?: Rematch
}

export type Rematch = { id: string; by: Color }

export type Promotion = 'q' | 'r' | 'b' | 'n'
export type MoveInput = { from: Square; to: Square; promotion?: Promotion }

export type Result<E extends string = never> =
  | { ok: true; record: GameRecord }
  | ([E] extends [never] ? never : { ok: false; error: E })

export type PlayError = 'not-a-player' | 'not-started' | 'game-over'
export type MoveError = PlayError | 'not-your-turn' | 'illegal-move'
export type RematchError = 'not-a-player' | 'not-finished'

export const COLORS: readonly Color[] = ['w', 'b']

export const opponent = (color: Color): Color => (color === 'w' ? 'b' : 'w')

const winFor = (color: Color): GameResult => (color === 'w' ? '1-0' : '0-1')

export function loadPosition(pgn: string): Chess {
  const chess = new Chess()
  if (pgn) chess.loadPgn(pgn)
  return chess
}

// The single place where status is derived. Every transition (seat filled, move made,
// resignation) recomputes from facts instead of patching flags.
function deriveStatus(facts: { seats: GameRecord['seats']; chess: Chess; resigned?: Color }): GameStatus {
  const { seats, chess, resigned } = facts
  if (resigned) return { kind: 'over', result: winFor(opponent(resigned)), reason: 'resign' }
  if (chess.isCheckmate()) return { kind: 'over', result: winFor(opponent(chess.turn())), reason: 'checkmate' }
  if (chess.isStalemate()) return { kind: 'over', result: '1/2-1/2', reason: 'stalemate' }
  if (chess.isInsufficientMaterial()) return { kind: 'over', result: '1/2-1/2', reason: 'insufficient' }
  if (chess.isThreefoldRepetition()) return { kind: 'over', result: '1/2-1/2', reason: 'threefold' }
  if (chess.isDrawByFiftyMoves()) return { kind: 'over', result: '1/2-1/2', reason: 'fifty-move' }
  return seats.w && seats.b ? { kind: 'active' } : { kind: 'waiting' }
}

export function colorOf(record: GameRecord, token: string): Color | 'spectator' {
  return COLORS.find((c) => record.seats[c]?.token === token) ?? 'spectator'
}

export function createGame(id: string, creatorToken: string, creatorColor: Color, now: number): Result {
  const seats: GameRecord['seats'] = { w: null, b: null }
  seats[creatorColor] = { token: creatorToken }
  const chess = new Chess()
  return { ok: true, record: { id, createdAt: now, pgn: chess.pgn(), seats, status: deriveStatus({ seats, chess }) } }
}

export function joinGame(record: GameRecord, token: string): Result {
  const open = COLORS.find((c) => record.seats[c] === null)
  if (colorOf(record, token) !== 'spectator' || !open) return { ok: true, record }
  const seats = { ...record.seats, [open]: { token } }
  return { ok: true, record: { ...record, seats, status: deriveStatus({ seats, chess: loadPosition(record.pgn) }) } }
}

function checkPlayable(record: GameRecord, token: string): { ok: true; color: Color } | { ok: false; error: PlayError } {
  const color = colorOf(record, token)
  if (color === 'spectator') return { ok: false, error: 'not-a-player' }
  if (record.status.kind === 'waiting') return { ok: false, error: 'not-started' }
  if (record.status.kind === 'over') return { ok: false, error: 'game-over' }
  return { ok: true, color }
}

export function applyMove(record: GameRecord, token: string, move: MoveInput): Result<MoveError> {
  const playable = checkPlayable(record, token)
  if (!playable.ok) return playable
  const chess = loadPosition(record.pgn)
  if (chess.turn() !== playable.color) return { ok: false, error: 'not-your-turn' }
  try {
    chess.move(move)
  } catch {
    return { ok: false, error: 'illegal-move' }
  }
  return { ok: true, record: { ...record, pgn: chess.pgn(), status: deriveStatus({ seats: record.seats, chess }) } }
}

export function resign(record: GameRecord, token: string): Result<PlayError> {
  const playable = checkPlayable(record, token)
  if (!playable.ok) return playable
  const status = deriveStatus({ seats: record.seats, chess: loadPosition(record.pgn), resigned: playable.color })
  return { ok: true, record: { ...record, status } }
}

export function planRematch(
  record: GameRecord,
  token: string,
): { ok: true; by: Color; seats: GameRecord['seats'] } | { ok: false; error: RematchError } {
  const by = colorOf(record, token)
  if (by === 'spectator') return { ok: false, error: 'not-a-player' }
  if (record.status.kind !== 'over') return { ok: false, error: 'not-finished' }
  return { ok: true, by, seats: { w: record.seats.b, b: record.seats.w } }
}

export function createRematch(id: string, seats: GameRecord['seats'], now: number): GameRecord {
  const chess = new Chess()
  return { id, createdAt: now, pgn: chess.pgn(), seats, status: deriveStatus({ seats, chess }) }
}
