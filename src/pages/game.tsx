import { useEffect, useMemo, useRef, useState, type ReactNode } from 'react'
import { Chess } from 'chess.js'
import { Check, Copy, Flag, Loader2, Plus, RotateCcw, WifiOff } from 'lucide-react'
import { AppearanceMenu } from '@/components/appearance-menu'
import { GameBoard } from '@/components/game-board'
import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
  AlertDialogTrigger,
} from '@/components/ui/alert-dialog'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { navigate } from '@/lib/router'
import { saveToken, tokenFor } from '@/lib/token'
import { useGame, type Connection } from '@/lib/use-game'
import { describeMove, PIECE_GLYPH } from '@/lib/describe-move'
import { cn } from '@/lib/utils'
import { loadPosition, opponent, type Color, type MoveInput, type OverReason, type Rematch } from '@/shared/game'
import type { ErrorCode, PublicGameView } from '@/shared/protocol'

const COLOR_NAME: Record<Color, string> = { w: 'White', b: 'Black' }

const REASON_TEXT: Record<OverReason, string> = {
  checkmate: 'by checkmate',
  resign: 'by resignation',
  stalemate: 'by stalemate',
  threefold: 'by threefold repetition',
  insufficient: 'by insufficient material',
  'fifty-move': 'by the fifty-move rule',
}

const ERROR_TEXT: Record<ErrorCode, string> = {
  'illegal-move': 'That move is not legal.',
  'not-your-turn': 'It is not your turn.',
  'not-started': 'Waiting for your opponent to join.',
  'game-over': 'The game is over.',
  'not-finished': 'The game is not over yet.',
  'not-a-player': 'Spectators cannot move.',
  'not-joined': 'Still connecting. Try again.',
  'bad-message': 'Something went wrong. Try again.',
}

function describe(view: PublicGameView, chess: Chess): { title: string; detail?: string } {
  const { status, you } = view
  if (status.kind === 'waiting') {
    return you === 'spectator'
      ? { title: 'Waiting for a second player' }
      : { title: 'Waiting for your opponent', detail: 'Send them the invite link to start.' }
  }
  if (status.kind === 'active') {
    const turn = chess.turn()
    const title = you === 'spectator' ? `${COLOR_NAME[turn]} to move` : turn === you ? 'Your move' : 'Their move'
    return { title, detail: chess.isCheck() ? 'Check!' : undefined }
  }
  const detail = REASON_TEXT[status.reason]
  if (status.result === '1/2-1/2') return { title: 'Draw', detail }
  const winner: Color = status.result === '1-0' ? 'w' : 'b'
  if (you === 'spectator') return { title: `${COLOR_NAME[winner]} wins`, detail }
  return { title: winner === you ? 'You won' : 'You lost', detail }
}

type Over = Extract<PublicGameView['status'], { kind: 'over' }>

function explain(status: Over, you: Color | 'spectator'): string {
  const loser: Color = status.result === '1-0' ? 'b' : 'w'
  const loserName = you === loser ? 'Your' : you === 'spectator' ? `${COLOR_NAME[loser]}'s` : "Your opponent's"
  switch (status.reason) {
    case 'checkmate':
      return `${loserName} king is under attack and has no move that escapes.`
    case 'resign':
      return you === loser ? 'You resigned.' : you === 'spectator' ? `${COLOR_NAME[loser]} resigned.` : 'Your opponent resigned.'
    case 'stalemate':
      return 'The player to move has no legal move but is not in check, so nobody wins.'
    case 'threefold':
      return 'The same position came up three times, so nobody wins.'
    case 'insufficient':
      return 'Neither side has enough pieces left to checkmate, so nobody wins.'
    case 'fifty-move':
      return 'Fifty moves each went by with no capture or pawn move, so nobody wins.'
  }
}

export function GamePage({ id }: { id: string }) {
  const token = useMemo(() => tokenFor(id), [id])
  const { view, connection, error, unconfirmedMove, send, move } = useGame(id, token)

  if (connection === 'missing' || !view) {
    return (
      <Shell connection={connection}>
        {connection === 'missing' ? (
          <MissingGame />
        ) : (
          <div className="text-muted-foreground flex items-center justify-center gap-2 py-24">
            <Loader2 className="size-5 animate-spin" /> Connecting…
          </div>
        )}
      </Shell>
    )
  }

  return (
    <Shell connection={connection}>
      <Game view={view} token={token} send={send} move={move} error={error} unconfirmedMove={unconfirmedMove} connection={connection} />
    </Shell>
  )
}

type GameProps = {
  view: PublicGameView
  token: string
  send: ReturnType<typeof useGame>['send']
  move: ReturnType<typeof useGame>['move']
  error: ErrorCode | null
  unconfirmedMove: ReturnType<typeof useGame>['unconfirmedMove']
  connection: Connection
}

function joinRematch(id: string, you: Color | 'spectator', token: string) {
  if (you !== 'spectator') saveToken(id, token)
  navigate(`/g/${id}`)
}

function Game({ view, token, send, move, error, unconfirmedMove, connection }: GameProps) {
  const chess = useMemo(() => loadPosition(view.pgn), [view.pgn])
  const you = view.you
  const orientation: Color = you === 'b' ? 'b' : 'w'
  const interactive =
    you !== 'spectator' && view.status.kind === 'active' && chess.turn() === you && !unconfirmedMove && connection === 'open'

  function tryMove(input: MoveInput) {
    const preview = new Chess(chess.fen())
    try {
      preview.move(input)
    } catch {
      return
    }
    move(input, preview.fen())
  }

  const [reviewing, setReviewing] = useState(false)
  const [requested, setRequested] = useState(false)
  const rematch = view.rematch
  const rematchId = rematch?.id

  useEffect(() => {
    if (requested && rematchId) joinRematch(rematchId, you, token)
  }, [requested, rematchId, you, token])
  const status = describe(view, chess)
  const isPlayer = you !== 'spectator'
  const canResign = isPlayer && view.status.kind === 'active'
  const isOver = view.status.kind === 'over'
  const endActions = (
    <EndActions
      you={you}
      rematch={rematch}
      starting={requested && !error}
      onRematch={() => setRequested(send({ type: 'rematch' }))}
      onJoin={() => rematch && joinRematch(rematch.id, you, token)}
    />
  )

  return (
    <div className="grid gap-4 md:grid-cols-[minmax(0,1fr)_18rem] md:items-start lg:grid-cols-[minmax(0,1fr)_20rem]">
      <div className="mx-auto flex w-full max-w-[min(100%,calc(100svh-10rem))] flex-col gap-2 md:max-w-[min(100%,calc(100svh-9rem))]">
        <PlayerStrip view={view} color={opponent(orientation)} />
        <div className="relative">
          <GameBoard
            position={chess}
            displayFen={unconfirmedMove?.fen ?? chess.fen()}
            orientation={orientation}
            playerColor={you}
            interactive={interactive}
            onMove={tryMove}
          />
          {view.status.kind === 'over' && !reviewing && (
            <GameOverOverlay
              title={status.title}
              detail={status.detail}
              explanation={explain(view.status, you)}
              onReview={() => setReviewing(true)}
            >
              {endActions}
            </GameOverOverlay>
          )}
        </div>
        <PlayerStrip view={view} color={orientation} />
      </div>

      <div className="flex flex-col gap-4">
        <Card size="sm">
          <CardHeader>
            <CardTitle className="text-xl">{status.title}</CardTitle>
            {status.detail && <CardDescription>{status.detail}</CardDescription>}
          </CardHeader>
          {(error || canResign || isOver) && (
            <CardContent className="flex flex-col gap-3">
              {error && <p className="text-destructive text-sm">{ERROR_TEXT[error]}</p>}
              {canResign && <ResignButton onResign={() => send({ type: 'resign' })} />}
              {isOver && endActions}
            </CardContent>
          )}
        </Card>

        {view.status.kind === 'waiting' && isPlayer && <InviteCard />}

        <MoveList chess={chess} />
      </div>
    </div>
  )
}

function Shell({ connection, children }: { connection: Connection; children: ReactNode }) {
  return (
    <div className="mx-auto flex min-h-svh max-w-6xl flex-col px-4 pb-6">
      <header className="flex h-14 items-center justify-between">
        <a
          href="/"
          onClick={(event) => {
            event.preventDefault()
            navigate('/')
          }}
          className="flex items-center gap-2 font-semibold"
        >
          <span className="text-2xl leading-none">♞</span> Chess
        </a>
        <div className="flex items-center gap-2">
          {connection === 'reconnecting' && (
            <Badge variant="outline" className="text-muted-foreground">
              <WifiOff /> Reconnecting…
            </Badge>
          )}
          <AppearanceMenu />
        </div>
      </header>
      <main className="flex-1">{children}</main>
    </div>
  )
}

function PlayerStrip({ view, color }: { view: PublicGameView; color: Color }) {
  const isYou = view.you === color
  const label = isYou ? 'You' : view.you === 'spectator' ? COLOR_NAME[color] : 'Opponent'
  const state = !view.seated[color] ? 'empty' : view.connected[color] ? 'online' : 'offline'
  return (
    <div className="flex items-center justify-between gap-2 px-1 text-sm">
      <div className="flex items-center gap-2">
        <span
          aria-hidden
          className={cn(
            'size-4 rounded-full border',
            color === 'w' ? 'border-neutral-400 bg-white' : 'border-neutral-600 bg-neutral-900',
          )}
        />
        <span className="font-medium">{label}</span>
        {view.you !== 'spectator' && <span className="text-muted-foreground">{COLOR_NAME[color]}</span>}
      </div>
      {!isYou && (
        <Badge variant={state === 'online' ? 'secondary' : 'outline'} className="gap-1.5">
          <span
            aria-hidden
            className={cn(
              'size-2 rounded-full',
              state === 'online' ? 'bg-emerald-500' : state === 'offline' ? 'bg-amber-500' : 'bg-muted-foreground/40',
            )}
          />
          {state === 'online' ? 'Online' : state === 'offline' ? 'Offline' : 'Not joined'}
        </Badge>
      )}
    </div>
  )
}

function InviteCard() {
  const [copied, setCopied] = useState(false)
  const link = window.location.href

  async function copy() {
    await navigator.clipboard.writeText(link)
    setCopied(true)
    setTimeout(() => setCopied(false), 2000)
  }

  return (
    <Card size="sm" className="ring-primary/30 ring-2">
      <CardHeader>
        <CardTitle>Invite a friend</CardTitle>
        <CardDescription>Whoever opens this link plays the other side.</CardDescription>
      </CardHeader>
      <CardContent className="flex flex-col gap-2">
        <code className="bg-muted truncate rounded-md px-2 py-1.5 text-xs">{link}</code>
        <Button size="lg" onClick={copy}>
          {copied ? <Check /> : <Copy />}
          {copied ? 'Copied' : 'Copy invite link'}
        </Button>
      </CardContent>
    </Card>
  )
}

function ResignButton({ onResign }: { onResign: () => void }) {
  return (
    <AlertDialog>
      <AlertDialogTrigger asChild>
        <Button variant="outline">
          <Flag /> Resign
        </Button>
      </AlertDialogTrigger>
      <AlertDialogContent size="sm">
        <AlertDialogHeader>
          <AlertDialogTitle>Resign this game?</AlertDialogTitle>
          <AlertDialogDescription>Your opponent wins. This cannot be undone.</AlertDialogDescription>
        </AlertDialogHeader>
        <AlertDialogFooter>
          <AlertDialogCancel>Keep playing</AlertDialogCancel>
          <AlertDialogAction variant="destructive" onClick={onResign}>
            Resign
          </AlertDialogAction>
        </AlertDialogFooter>
      </AlertDialogContent>
    </AlertDialog>
  )
}

function MoveList({ chess }: { chess: Chess }) {
  const history = chess.history({ verbose: true })
  const list = useRef<HTMLOListElement>(null)
  useEffect(() => {
    if (list.current) list.current.scrollTop = list.current.scrollHeight
    // oxlint-disable-next-line react/exhaustive-effect-dependencies -- scroll to the newest move only when one is added
  }, [history.length])

  return (
    <Card size="sm">
      <CardHeader>
        <CardTitle>Moves</CardTitle>
      </CardHeader>
      <CardContent>
        {history.length === 0 ? (
          <p className="text-muted-foreground text-sm">No moves yet.</p>
        ) : (
          <ol ref={list} className="flex max-h-72 flex-col gap-1 overflow-y-auto text-sm">
            {history.map((move, i) => (
              <li key={i} className="flex items-baseline gap-2">
                <span className="text-muted-foreground w-6 shrink-0 text-right tabular-nums">
                  {i % 2 === 0 ? `${i / 2 + 1}.` : ''}
                </span>
                <span aria-label={COLOR_NAME[move.color]} className="w-5 shrink-0 text-center text-lg leading-none">
                  {PIECE_GLYPH[move.color][move.piece]}
                </span>
                <span className="flex-1">{describeMove(move)}</span>
                <span className="text-muted-foreground font-mono text-xs" title="Standard chess notation">
                  {move.san}
                </span>
              </li>
            ))}
          </ol>
        )}
      </CardContent>
    </Card>
  )
}

function NewGameButton({ variant }: { variant?: 'outline' }) {
  return (
    <Button variant={variant} onClick={() => navigate('/')}>
      <Plus /> New game
    </Button>
  )
}

function EndActions({
  you,
  rematch,
  starting,
  onRematch,
  onJoin,
}: {
  you: Color | 'spectator'
  rematch: Rematch | undefined
  starting: boolean
  onRematch: () => void
  onJoin: () => void
}) {
  if (you === 'spectator') return rematch ? <Button onClick={onJoin}>Watch the rematch</Button> : <NewGameButton />
  if (starting) {
    return (
      <Button disabled>
        <Loader2 className="animate-spin" /> Starting rematch…
      </Button>
    )
  }
  if (rematch) {
    return (
      <>
        {rematch.by !== you && <p className="text-sm font-medium">Your opponent wants a rematch.</p>}
        <Button onClick={onJoin}>
          <RotateCcw /> Play rematch
        </Button>
        <NewGameButton variant="outline" />
      </>
    )
  }
  return (
    <>
      <Button onClick={onRematch}>
        <RotateCcw /> Rematch
      </Button>
      <NewGameButton variant="outline" />
    </>
  )
}

function GameOverOverlay({
  title,
  detail,
  explanation,
  onReview,
  children,
}: {
  title: string
  detail?: string
  explanation: string
  onReview: () => void
  children: ReactNode
}) {
  return (
    <div className="absolute inset-0 z-20 flex items-center justify-center rounded-lg bg-black/45 p-4 backdrop-blur-[1px]">
      <div role="dialog" aria-label="Game over" className="bg-popover w-full max-w-xs rounded-xl p-5 text-center shadow-xl">
        <p className="text-muted-foreground text-xs font-medium tracking-wide uppercase">Game over</p>
        <p className="mt-1 text-2xl font-semibold">{title}</p>
        {detail && <p className="text-muted-foreground text-sm">{detail}</p>}
        <p className="mt-3 text-sm">{explanation}</p>
        <div className="mt-4 flex flex-col gap-2">
          {children}
          <Button variant="ghost" onClick={onReview}>
            See the final position
          </Button>
        </div>
      </div>
    </div>
  )
}

function MissingGame() {
  return (
    <Card className="mx-auto mt-16 max-w-sm text-center">
      <CardHeader>
        <CardTitle>Game not found</CardTitle>
        <CardDescription>This link is wrong or the game expired after a few days of inactivity.</CardDescription>
      </CardHeader>
      <CardContent>
        <Button onClick={() => navigate('/')}>Start a new game</Button>
      </CardContent>
    </Card>
  )
}
