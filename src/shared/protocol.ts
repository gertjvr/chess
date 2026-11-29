import type { Square } from 'chess.js'
import { z } from 'zod'
import { PROMOTIONS, type Color, type GameRecord, type MoveError, type PlayError, type RematchError } from './game'

const square = z.custom<Square>((v) => typeof v === 'string' && /^[a-h][1-8]$/.test(v))

export const ClientMsg = z.discriminatedUnion('type', [
  z.object({ type: z.literal('join'), token: z.string().min(8).max(64) }),
  z.object({
    type: z.literal('move'),
    from: square,
    to: square,
    promotion: z.enum(PROMOTIONS).optional(),
  }),
  z.object({ type: z.literal('resign') }),
  z.object({ type: z.literal('rematch') }),
])
export type ClientMsg = z.infer<typeof ClientMsg>

export const CreateGameBody = z.object({
  color: z.enum(['w', 'b', 'random']),
  token: z.string().min(8).max(64),
})
export type CreateGameBody = z.infer<typeof CreateGameBody>

export type PublicGameView = Omit<GameRecord, 'seats'> & {
  seated: Record<Color, boolean>
  you: Color | 'spectator'
  connected: Record<Color, boolean>
}

export type ErrorCode = MoveError | PlayError | RematchError | 'bad-message' | 'not-joined'

export type ServerMsg = { type: 'state'; view: PublicGameView } | { type: 'error'; code: ErrorCode }

export function toPublicView(
  record: GameRecord,
  you: Color | 'spectator',
  connected: Record<Color, boolean>,
): PublicGameView {
  const { seats, ...rest } = record
  return { ...rest, seated: { w: seats.w !== null, b: seats.b !== null }, you, connected }
}
