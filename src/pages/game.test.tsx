// @vitest-environment jsdom
import { afterEach, describe, expect, it, vi } from 'vitest'
import { cleanup, render, screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import type { useGame } from '@/lib/use-game'
import type { ClientMsg, PublicGameView } from '@/shared/protocol'
import { GamePage } from './game'

type Game = ReturnType<typeof useGame>
type Seat = PublicGameView['you']
const hook = vi.hoisted(() => ({ game: undefined as unknown }))
vi.mock('@/lib/use-game', () => ({ useGame: () => hook.game }))

afterEach(cleanup)

const FOOLS_MATE = '1. f3 e5 2. g4 Qh4#'

const view = (overrides: Partial<PublicGameView> = {}): PublicGameView => ({
  id: 'g1',
  createdAt: 0,
  pgn: '',
  status: { kind: 'active' },
  seated: { w: true, b: true },
  you: 'w',
  connected: { w: true, b: true },
  ...overrides,
})

const over = (
  result: '1-0' | '0-1' | '1/2-1/2',
  reason: Extract<PublicGameView['status'], { kind: 'over' }>['reason'],
): PublicGameView['status'] => ({ kind: 'over', result, reason })

function show(v: PublicGameView | null, overrides: Partial<Game> = {}) {
  const game: Game = {
    view: v,
    error: null,
    unconfirmedMove: null,
    connection: 'open',
    send: vi.fn<(msg: ClientMsg) => boolean>(() => true),
    move: vi.fn<Game['move']>(),
    ...overrides,
  }
  hook.game = game
  render(<GamePage id="g1" />)
  return game
}

const gameOver = () => screen.getByRole('dialog', { name: 'Game over' })
const resignButton = () => screen.queryByRole('button', { name: 'Resign' })

describe('turn banner', () => {
  it.each<[Seat, string, string]>([
    ['w', '', 'Your move'],
    ['b', '', 'Their move'],
    ['spectator', '', 'White to move'],
    ['w', '1. e4', 'Their move'],
    ['b', '1. e4', 'Your move'],
    ['spectator', '1. e4', 'Black to move'],
  ])('tells %s after "%s": %s', (you, pgn, banner) => {
    show(view({ you, pgn }))
    expect(screen.getByText(banner)).toBeTruthy()
  })

  it('says check when the side to move is in check', () => {
    show(view({ pgn: '1. e4 f5 2. Qh5+', you: 'b' }))
    expect(screen.getByText('Check!')).toBeTruthy()
  })

  it('does not say check otherwise', () => {
    show(view({ pgn: '1. e4 e5' }))
    expect(screen.queryByText('Check!')).toBeNull()
  })
})

describe('resign', () => {
  it.each<Seat>(['w', 'b'])('is offered to %s in an active game', (you) => {
    show(view({ you }))
    expect(resignButton()).not.toBeNull()
  })

  it('is not offered to a spectator', () => {
    show(view({ you: 'spectator' }))
    expect(resignButton()).toBeNull()
  })

  it.each<[string, PublicGameView['status']]>([
    ['while waiting for a second player', { kind: 'waiting' }],
    ['once the game is over', over('1-0', 'resign')],
  ])('is not offered %s', (_, status) => {
    show(view({ status }))
    expect(resignButton()).toBeNull()
  })

  it('sends resign only after the player confirms', async () => {
    const user = userEvent.setup()
    const { send } = show(view())
    await user.click(screen.getByRole('button', { name: 'Resign' }))
    const confirm = screen.getByRole('alertdialog', { name: 'Resign this game?' })
    expect(send).not.toHaveBeenCalled()
    await user.click(within(confirm).getByRole('button', { name: 'Resign' }))
    expect(send).toHaveBeenCalledExactlyOnceWith({ type: 'resign' })
  })

  it('sends nothing when the player keeps playing', async () => {
    const user = userEvent.setup()
    const { send } = show(view())
    await user.click(screen.getByRole('button', { name: 'Resign' }))
    await user.click(screen.getByRole('button', { name: 'Keep playing' }))
    expect(screen.queryByRole('alertdialog')).toBeNull()
    expect(send).not.toHaveBeenCalled()
  })
})

describe('game over', () => {
  it.each<[Seat, '1-0' | '0-1', string]>([
    ['w', '1-0', 'You won'],
    ['b', '1-0', 'You lost'],
    ['spectator', '1-0', 'White wins'],
    ['w', '0-1', 'You lost'],
    ['b', '0-1', 'You won'],
    ['spectator', '0-1', 'Black wins'],
  ])('tells %s after %s: %s', (you, result, title) => {
    show(view({ you, status: over(result, 'resign') }))
    expect(within(gameOver()).getByText(title)).toBeTruthy()
  })

  it('announces a draw', () => {
    show(view({ status: over('1/2-1/2', 'stalemate') }))
    expect(within(gameOver()).getByText('Draw')).toBeTruthy()
    expect(within(gameOver()).getByText('by stalemate')).toBeTruthy()
    expect(within(gameOver()).getByText(/nobody wins/)).toBeTruthy()
  })

  it.each<[Seat, string]>([
    ['b', 'You resigned.'],
    ['w', 'Your opponent resigned.'],
    ['spectator', 'Black resigned.'],
  ])('explains a resignation by black to %s', (you, explanation) => {
    show(view({ you, status: over('1-0', 'resign') }))
    expect(within(gameOver()).getByText('by resignation')).toBeTruthy()
    expect(within(gameOver()).getByText(explanation)).toBeTruthy()
  })

  it.each<[Seat, string]>([
    ['w', 'You resigned.'],
    ['b', 'Your opponent resigned.'],
    ['spectator', 'White resigned.'],
  ])('explains a resignation by white to %s', (you, explanation) => {
    show(view({ you, status: over('0-1', 'resign') }))
    expect(within(gameOver()).getByText(explanation)).toBeTruthy()
  })

  it.each<[Seat, string]>([
    ['w', 'Your king'],
    ['b', "Your opponent's king"],
    ['spectator', "White's king"],
  ])("names white's mated king to %s after fool's mate", (you, king) => {
    show(view({ you, pgn: FOOLS_MATE, status: over('0-1', 'checkmate') }))
    const dialog = gameOver()
    expect(within(dialog).getByText('by checkmate')).toBeTruthy()
    expect(within(dialog).getByText(`${king} is under attack and has no move that escapes.`)).toBeTruthy()
  })

  it('lets the player dismiss the dialog to see the final position', async () => {
    const user = userEvent.setup()
    show(view({ status: over('1-0', 'resign') }))
    await user.click(within(gameOver()).getByRole('button', { name: 'See the final position' }))
    expect(screen.queryByRole('dialog', { name: 'Game over' })).toBeNull()
    expect(screen.getByText('You won')).toBeTruthy()
  })
})

describe('rematch', () => {
  it('lets a player ask for a rematch', async () => {
    const user = userEvent.setup()
    const { send } = show(view({ status: over('1-0', 'resign') }))
    await user.click(within(gameOver()).getByRole('button', { name: 'Rematch' }))
    expect(send).toHaveBeenCalledExactlyOnceWith({ type: 'rematch' })
  })

  it('tells a player the opponent wants a rematch and lets them join it', async () => {
    const user = userEvent.setup()
    show(view({ status: over('1-0', 'resign'), rematch: { id: 'r1', by: 'b' } }))
    const dialog = gameOver()
    expect(within(dialog).getByText('Your opponent wants a rematch.')).toBeTruthy()
    await user.click(within(dialog).getByRole('button', { name: 'Play rematch' }))
    expect(window.location.pathname).toBe('/g/r1')
  })

  it('does not tell a player their own rematch request came from the opponent', () => {
    show(view({ status: over('1-0', 'resign'), rematch: { id: 'r1', by: 'w' } }))
    expect(within(gameOver()).queryByText('Your opponent wants a rematch.')).toBeNull()
    expect(within(gameOver()).getByRole('button', { name: 'Play rematch' })).toBeTruthy()
  })

  it('lets a spectator watch the rematch', () => {
    show(view({ you: 'spectator', status: over('1-0', 'resign'), rematch: { id: 'r1', by: 'b' } }))
    expect(within(gameOver()).getByRole('button', { name: 'Watch the rematch' })).toBeTruthy()
    expect(within(gameOver()).queryByRole('button', { name: 'Rematch' })).toBeNull()
  })

  it('offers a spectator a new game when there is no rematch', () => {
    show(view({ you: 'spectator', status: over('1-0', 'resign') }))
    expect(within(gameOver()).getByRole('button', { name: 'New game' })).toBeTruthy()
    expect(within(gameOver()).queryByRole('button', { name: 'Rematch' })).toBeNull()
  })
})

describe('waiting for a second player', () => {
  it('asks the creator to invite a friend', () => {
    show(view({ status: { kind: 'waiting' }, seated: { w: true, b: false }, connected: { w: true, b: false } }))
    expect(screen.getByText('Waiting for your opponent')).toBeTruthy()
    expect(screen.getByText('Invite a friend')).toBeTruthy()
    expect(screen.getByText('Not joined')).toBeTruthy()
  })

  it('shows a spectator no invite card', () => {
    show(view({ you: 'spectator', status: { kind: 'waiting' }, seated: { w: true, b: false } }))
    expect(screen.getByText('Waiting for a second player')).toBeTruthy()
    expect(screen.queryByText('Invite a friend')).toBeNull()
  })
})

describe('connection', () => {
  it('says the game is missing', () => {
    show(null, { connection: 'missing' })
    expect(screen.getByText('Game not found')).toBeTruthy()
  })

  it('says it is connecting before the first view arrives', () => {
    show(null, { connection: 'connecting' })
    expect(screen.getByText('Connecting…')).toBeTruthy()
  })

  it('shows a reconnecting badge', () => {
    show(view(), { connection: 'reconnecting' })
    expect(screen.getByText('Reconnecting…')).toBeTruthy()
  })

  it('does not show the badge while connected', () => {
    show(view())
    expect(screen.queryByText('Reconnecting…')).toBeNull()
  })
})

describe('player strips', () => {
  it('labels you and an offline opponent for a player', () => {
    show(view({ connected: { w: true, b: false } }))
    expect(screen.getByText('You')).toBeTruthy()
    expect(screen.getByText('Opponent')).toBeTruthy()
    expect(screen.getByText('Offline')).toBeTruthy()
  })

  it('labels both sides by color for a spectator', () => {
    show(view({ you: 'spectator' }))
    expect(screen.queryByText('You')).toBeNull()
    expect(screen.getByText('White')).toBeTruthy()
    expect(screen.getByText('Black')).toBeTruthy()
    expect(screen.getAllByText('Online')).toHaveLength(2)
  })
})

it('shows the error the server sent', () => {
  show(view(), { error: 'not-your-turn' })
  expect(screen.getByText('It is not your turn.')).toBeTruthy()
})
