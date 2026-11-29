import { useState, type CSSProperties } from 'react'
import type { Chess, Square } from 'chess.js'
import { Chessboard, defaultPieces } from 'react-chessboard'
import type { Color, MoveInput, Promotion } from '@/shared/game'

type Props = {
  position: Chess
  displayFen: string
  orientation: Color
  playerColor: Color | 'spectator'
  interactive: boolean
  onMove: (move: MoveInput) => void
}

const PROMOTIONS: Promotion[] = ['q', 'r', 'b', 'n']

const LAST_MOVE: CSSProperties = { backgroundColor: 'rgba(255, 214, 10, 0.4)' }
const SELECTED: CSSProperties = { backgroundColor: 'rgba(255, 214, 10, 0.6)' }
const CHECK: CSSProperties = { background: 'radial-gradient(circle, rgba(239, 68, 68, 0.85) 25%, rgba(239, 68, 68, 0) 75%)' }
const QUIET_TARGET: CSSProperties = { background: 'radial-gradient(circle, rgba(0, 0, 0, 0.22) 22%, transparent 24%)' }
const CAPTURE_TARGET: CSSProperties = { background: 'radial-gradient(circle, transparent 56%, rgba(0, 0, 0, 0.22) 58%)' }

function kingSquare(chess: Chess, color: Color): Square | undefined {
  return chess
    .board()
    .flat()
    .find((p) => p?.type === 'k' && p.color === color)?.square
}

export function GameBoard({ position, displayFen, orientation, playerColor, interactive, onMove }: Props) {
  const [selected, setSelected] = useState<Square | null>(null)
  const [promotion, setPromotion] = useState<{ from: Square; to: Square } | null>(null)

  const targets = selected && interactive ? position.moves({ square: selected, verbose: true }) : []
  const lastMove = position.history({ verbose: true }).at(-1)
  const ownsPiece = (pieceType: string | undefined) => interactive && pieceType?.[0] === playerColor

  function tryMove(from: Square, to: Square): boolean {
    setSelected(null)
    const candidates = position.moves({ square: from, verbose: true }).filter((m) => m.to === to)
    if (candidates.length === 0) return false
    if (candidates.some((m) => m.promotion)) {
      setPromotion({ from, to })
      return false
    }
    onMove({ from, to })
    return true
  }

  const squareStyles: Record<string, CSSProperties> = {}
  if (lastMove) squareStyles[lastMove.from] = squareStyles[lastMove.to] = LAST_MOVE
  if (position.isCheck()) {
    const king = kingSquare(position, position.turn())
    if (king) squareStyles[king] = CHECK
  }
  if (selected) squareStyles[selected] = SELECTED
  for (const move of targets) squareStyles[move.to] = move.captured ? CAPTURE_TARGET : QUIET_TARGET

  return (
    <div className="relative w-full touch-manipulation select-none">
      <Chessboard
        options={{
          id: 'game',
          position: displayFen,
          boardOrientation: orientation === 'w' ? 'white' : 'black',
          allowDragging: interactive,
          allowDrawingArrows: true,
          squareStyles,
          boardStyle: { borderRadius: '0.5rem', overflow: 'hidden' },
          canDragPiece: ({ piece }) => ownsPiece(piece.pieceType),
          onPieceDrag: ({ square }) => setSelected(square as Square | null),
          onPieceDrop: ({ sourceSquare, targetSquare }) =>
            targetSquare ? tryMove(sourceSquare as Square, targetSquare as Square) : false,
          onSquareClick: ({ square, piece }) => {
            if (!interactive) return
            if (selected && targets.some((m) => m.to === square)) {
              tryMove(selected, square as Square)
            } else if (ownsPiece(piece?.pieceType) && selected !== square) {
              setSelected(square as Square)
            } else {
              setSelected(null)
            }
          },
        }}
      />
      {promotion && playerColor !== 'spectator' && (
        <div
          className="absolute inset-0 z-10 flex items-center justify-center rounded-lg bg-black/40 backdrop-blur-[2px]"
          onClick={() => setPromotion(null)}
        >
          <div
            role="dialog"
            aria-label="Choose promotion piece"
            className="bg-popover flex gap-1 rounded-xl p-2 shadow-xl"
            onClick={(event) => event.stopPropagation()}
          >
            {PROMOTIONS.map((piece) => {
              const key = `${playerColor}${piece.toUpperCase()}`
              return (
                <button
                  key={piece}
                  type="button"
                  aria-label={`Promote to ${{ q: 'queen', r: 'rook', b: 'bishop', n: 'knight' }[piece]}`}
                  className="hover:bg-muted focus-visible:ring-ring/50 size-16 rounded-lg p-1 outline-none focus-visible:ring-3 sm:size-20"
                  onClick={() => {
                    onMove({ ...promotion, promotion: piece })
                    setPromotion(null)
                  }}
                >
                  {defaultPieces[key]?.()}
                </button>
              )
            })}
          </div>
        </div>
      )}
    </div>
  )
}
