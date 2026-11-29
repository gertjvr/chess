import { createContext, use, useState, type CSSProperties, type ReactNode } from 'react'
import type { Chess, Square } from 'chess.js'
import { Chessboard } from 'react-chessboard'
import { usePreferences } from '@/lib/preferences'
import type { Color, MoveInput, Promotion } from '@/shared/game'
import { BOARD_THEMES } from '@/themes'

type Selection =
  | { kind: 'idle' }
  | { kind: 'selected'; square: Square }
  | { kind: 'promoting'; from: Square; to: Square }

const IDLE: Selection = { kind: 'idle' }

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
const quietTarget = (color: string): CSSProperties => ({ background: `radial-gradient(circle, ${color} 22%, transparent 24%)` })
const captureTarget = (color: string): CSSProperties => ({ background: `radial-gradient(circle, transparent 56%, ${color} 58%)` })

type BoardMarks = {
  squareStyles: Partial<Record<string, CSSProperties>>
  targetKinds: Partial<Record<string, 'quiet' | 'capture'>>
}

const BoardMarksContext = createContext<BoardMarks>({ squareStyles: {}, targetKinds: {} })

function MarkedSquare({ square, children }: { square: string; children?: ReactNode }) {
  const { squareStyles, targetKinds } = use(BoardMarksContext)
  return (
    <div data-move-target={targetKinds[square]} style={{ width: '100%', height: '100%', ...squareStyles[square] }}>
      {children}
    </div>
  )
}

function renderSquare({ square, children }: { square: string; children?: ReactNode }) {
  return <MarkedSquare square={square}>{children}</MarkedSquare>
}

function kingSquare(chess: Chess, color: Color): Square | undefined {
  return chess
    .board()
    .flat()
    .find((p) => p?.type === 'k' && p.color === color)?.square
}

export function GameBoard({ position, displayFen, orientation, playerColor, interactive, onMove }: Props) {
  const [selection, setSelection] = useState<Selection>(IDLE)
  const [{ boardTheme }] = usePreferences()
  const theme = BOARD_THEMES[boardTheme]
  const selected = selection.kind === 'selected' ? selection.square : null

  const targets = selected && interactive ? position.moves({ square: selected, verbose: true }) : []
  const lastMove = position.history({ verbose: true }).at(-1)
  const ownsPiece = (pieceType: string | undefined) => interactive && pieceType?.[0] === playerColor

  function tryMove(from: Square, to: Square): boolean {
    setSelection(IDLE)
    const candidates = position.moves({ square: from, verbose: true }).filter((m) => m.to === to)
    if (candidates.length === 0) return false
    if (candidates.some((m) => m.promotion)) {
      setSelection({ kind: 'promoting', from, to })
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
  const targetKinds: Partial<Record<Square, 'quiet' | 'capture'>> = {}
  for (const move of targets) {
    targetKinds[move.to] = move.captured ? 'capture' : 'quiet'
    squareStyles[move.to] = move.captured ? captureTarget(theme.targetColor) : quietTarget(theme.targetColor)
  }

  return (
    <div className="relative w-full touch-manipulation select-none">
      <BoardMarksContext value={{ squareStyles, targetKinds }}>
        <Chessboard
          options={{
            id: 'game',
            position: displayFen,
            boardOrientation: orientation === 'w' ? 'white' : 'black',
            allowDragging: interactive,
            allowDrawingArrows: true,
            squareStyles,
            pieces: theme.pieces,
            squareRenderer: renderSquare,
            boardStyle: { borderRadius: '0.5rem', overflow: 'hidden', ...theme.boardStyle },
            lightSquareStyle: theme.lightSquareStyle,
            darkSquareStyle: theme.darkSquareStyle,
            lightSquareNotationStyle: theme.lightSquareNotationStyle,
            darkSquareNotationStyle: theme.darkSquareNotationStyle,
            canDragPiece: ({ piece }) => ownsPiece(piece.pieceType),
            onPieceDrag: ({ square }) => setSelection(square ? { kind: 'selected', square: square as Square } : IDLE),
            onPieceDrop: ({ sourceSquare, targetSquare }) =>
              targetSquare ? tryMove(sourceSquare as Square, targetSquare as Square) : false,
            onSquareClick: ({ square, piece }) => {
              if (!interactive) return
              if (selected && targets.some((m) => m.to === square)) {
                tryMove(selected, square as Square)
              } else if (ownsPiece(piece?.pieceType) && selected !== square) {
                setSelection({ kind: 'selected', square: square as Square })
              } else {
                setSelection(IDLE)
              }
            },
          }}
        />
      </BoardMarksContext>
      {selection.kind === 'promoting' && playerColor !== 'spectator' && (
        <div
          className="absolute inset-0 z-10 flex items-center justify-center rounded-lg bg-black/40 backdrop-blur-[2px]"
          onClick={() => setSelection(IDLE)}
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
                    onMove({ from: selection.from, to: selection.to, promotion: piece })
                    setSelection(IDLE)
                  }}
                >
                  {theme.pieces[key]?.()}
                </button>
              )
            })}
          </div>
        </div>
      )}
    </div>
  )
}
