import { useEffect, useMemo, useRef, useState, type ReactNode } from 'react'
import { Chess } from 'chess.js'
import { Check, Copy, Flag, Loader2, WifiOff } from 'lucide-react'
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
import { tokenFor } from '@/lib/token'
import { useGame, type Connection } from '@/lib/use-game'
import { cn } from '@/lib/utils'
import { loadPosition, opponent, type Color, type MoveInput, type OverReason } from '@/shared/game'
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

export function GamePage({ id }: { id: string }) {
  const token = useMemo(() => tokenFor(id), [id])
  const { view, connection, error, errorSeq, send } = useGame(id, token)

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
      <Game view={view} send={send} error={error} errorSeq={errorSeq} connection={connection} />
    </Shell>
  )
}

type GameProps = {
  view: PublicGameView
  send: ReturnType<typeof useGame>['send']
  error: ErrorCode | null
  errorSeq: number
  connection: Connection
}

function Game({ view, send, error, errorSeq, connection }: GameProps) {
  const chess = useMemo(() => loadPosition(view.pgn), [view.pgn])
  const [pending, setPending] = useState<{ basePgn: string; errorSeq: number; fen: string } | null>(null)
  // A pending move is shown until the server answers: a new PGN supersedes it, an error rejects it.
  const showPending = pending?.basePgn === view.pgn && pending.errorSeq === errorSeq
  const you = view.you
  const orientation: Color = you === 'b' ? 'b' : 'w'
  const interactive =
    you !== 'spectator' && view.status.kind === 'active' && chess.turn() === you && !showPending && connection === 'open'

  function move(input: MoveInput) {
    const preview = new Chess(chess.fen())
    try {
      preview.move(input)
    } catch {
      return
    }
    if (send({ type: 'move', ...input })) setPending({ basePgn: view.pgn, errorSeq, fen: preview.fen() })
  }

  const status = describe(view, chess)
  const isPlayer = you !== 'spectator'
  const canResign = isPlayer && view.status.kind === 'active'

  return (
    <div className="grid gap-4 md:grid-cols-[minmax(0,1fr)_18rem] md:items-start lg:grid-cols-[minmax(0,1fr)_20rem]">
      <div className="mx-auto flex w-full max-w-[min(100%,calc(100svh-10rem))] flex-col gap-2 md:max-w-[min(100%,calc(100svh-9rem))]">
        <PlayerStrip view={view} color={opponent(orientation)} />
        <GameBoard
          position={chess}
          displayFen={showPending ? pending.fen : chess.fen()}
          orientation={orientation}
          playerColor={you}
          interactive={interactive}
          onMove={move}
        />
        <PlayerStrip view={view} color={orientation} />
      </div>

      <div className="flex flex-col gap-4">
        <Card size="sm">
          <CardHeader>
            <CardTitle className="text-xl">{status.title}</CardTitle>
            {status.detail && <CardDescription>{status.detail}</CardDescription>}
          </CardHeader>
          {(error || canResign) && (
            <CardContent className="flex flex-col gap-3">
              {error && <p className="text-destructive text-sm">{ERROR_TEXT[error]}</p>}
              {canResign && <ResignButton onResign={() => send({ type: 'resign' })} />}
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
        {connection === 'reconnecting' && (
          <Badge variant="outline" className="text-muted-foreground">
            <WifiOff /> Reconnecting…
          </Badge>
        )}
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
  const history = chess.history()
  const list = useRef<HTMLOListElement>(null)
  useEffect(() => {
    if (list.current) list.current.scrollTop = list.current.scrollHeight
  }, [history.length])

  const rows = Array.from({ length: Math.ceil(history.length / 2) }, (_, i) => ({
    n: i + 1,
    white: history[i * 2],
    black: history[i * 2 + 1],
  }))

  return (
    <Card size="sm">
      <CardHeader>
        <CardTitle>Moves</CardTitle>
      </CardHeader>
      <CardContent>
        {rows.length === 0 ? (
          <p className="text-muted-foreground text-sm">No moves yet.</p>
        ) : (
          <ol ref={list} className="grid max-h-64 grid-cols-[2.5rem_1fr_1fr] gap-y-0.5 overflow-y-auto font-mono text-sm">
            {rows.map((row) => (
              <li key={row.n} className="contents">
                <span className="text-muted-foreground">{row.n}.</span>
                <span>{row.white}</span>
                <span>{row.black ?? ''}</span>
              </li>
            ))}
          </ol>
        )}
      </CardContent>
    </Card>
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
