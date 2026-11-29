import { mkdirSync, writeFileSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { chromium, type Browser, type Page } from 'playwright'

type Ctx = { browser: Browser; base: string; step: (page: Page, label: string) => Promise<void> }
type Journey = (ctx: Ctx) => Promise<void>

const [journeyName = 'list', base = 'http://localhost:4173'] = process.argv.slice(2)
const headed = process.env.HEADED === '1'

async function launchBrowser(): Promise<Browser> {
  try {
    return await chromium.launch({ channel: 'chrome', headless: !headed })
  } catch {
    return await chromium.launch({ headless: !headed })
  }
}

async function newPlayer(ctx: Ctx): Promise<Page> {
  const context = await ctx.browser.newContext({ viewport: { width: 1280, height: 860 } })
  return context.newPage()
}

async function connected(page: Page): Promise<void> {
  await page.waitForFunction(() => {
    const live = document.querySelector('[data-phx-main]')
    return !live || live.classList.contains('phx-connected')
  })
}

async function title(page: Page, text: string): Promise<void> {
  await page.getByText(text, { exact: true }).first().waitFor({ timeout: 10_000 })
}

async function hasMoveDot(page: Page, square: string): Promise<boolean> {
  await page.waitForFunction(() => !document.querySelector('.phx-click-loading'))
  return (await page.locator(`[data-square="${square}"] [data-move-target]`).count()) > 0
}

async function createGame(ctx: Ctx, color: 'White' | 'Black' | 'Random'): Promise<{ page: Page; url: string }> {
  const page = await newPlayer(ctx)
  await page.goto(ctx.base)
  await connected(page)
  await page.getByRole('radio', { name: color }).click()
  await ctx.step(page, `home-${color.toLowerCase()}-selected`)
  await page.getByRole('button', { name: 'Create game' }).click()
  await page.waitForURL(/\/g\/[A-Za-z0-9]+$/)
  await title(page, 'Waiting for your opponent')
  await ctx.step(page, 'creator-waiting')
  return { page, url: page.url() }
}

async function openGame(ctx: Ctx, url: string, label: string): Promise<Page> {
  const page = await newPlayer(ctx)
  await page.goto(url)
  await connected(page)
  await page.locator('[data-square="e2"]').waitFor()
  await ctx.step(page, label)
  return page
}

async function startGame(ctx: Ctx): Promise<{ white: Page; black: Page; url: string }> {
  const { page: white, url } = await createGame(ctx, 'White')
  const black = await openGame(ctx, url, 'black-joined')
  await title(white, 'Your move')
  await title(black, 'Their move')
  await white.getByText('Online', { exact: true }).waitFor()
  await ctx.step(white, 'white-sees-opponent-online')
  return { white, black, url }
}

async function squareColor(page: Page, square: string): Promise<string> {
  return page.locator(`[data-square="${square}"]`).evaluate((el) => getComputedStyle(el).backgroundColor)
}

async function isDark(page: Page): Promise<boolean> {
  return page.evaluate(() => document.querySelector('.dark') !== null)
}

async function isChecked(page: Page, radio: string): Promise<boolean> {
  return (await page.getByRole('radio', { name: radio, exact: true }).getAttribute('aria-checked')) === 'true'
}

async function play(page: Page, from: string, to: string): Promise<void> {
  await title(page, 'Your move')
  await page.locator(`[data-square="${from}"]`).click()
  await page.locator(`[data-square="${to}"]`).click()
  await title(page, 'Their move')
}

async function playLine(ctx: Ctx, players: { white: Page; black: Page }, line: string[]): Promise<void> {
  for (const [i, move] of line.entries()) {
    const page = i % 2 === 0 ? players.white : players.black
    await play(page, move.slice(0, 2), move.slice(2, 4))
  }
  await ctx.step(players.white, `after-${line.length}-plies`)
}

const journeys: Record<string, Journey> = {
  async 'invite-join'(ctx) {
    const { white, black } = await startGame(ctx)
    const whiteTitle = await white.getByText('Your move', { exact: true }).isVisible()
    const blackFlipped = await black.locator('[data-square="h1"]').evaluate((h1) => {
      const a8 = document.querySelector('[data-square="a8"]')!
      return h1.getBoundingClientRect().top < a8.getBoundingClientRect().top
    })
    if (!whiteTitle || !blackFlipped) throw new Error(`white title ${whiteTitle}, black board flipped ${blackFlipped}`)
    await ctx.step(black, 'black-board-flipped')
    await white.locator('[data-square="e2"]').click()
    if (!(await hasMoveDot(white, 'e4'))) throw new Error('white selected e2 but e4 shows no legal-move dot')
    await ctx.step(white, 'white-legal-move-dots')
  },

  async 'fools-mate'(ctx) {
    const players = await startGame(ctx)
    await playLine(ctx, players, ['f2f3', 'e7e5', 'g2g4'])
    await title(players.black, 'Your move')
    await players.black.locator('[data-square="d8"]').click()
    await players.black.locator('[data-square="h4"]').click()
    await title(players.black, 'You won')
    await title(players.white, 'You lost')
    const overlay = players.white.getByRole('dialog', { name: 'Game over' })
    await overlay.getByText('Your king is under attack and has no move that escapes.').waitFor()
    await players.black.getByRole('dialog', { name: 'Game over' }).getByText("Your opponent's king").waitFor()
    await ctx.step(players.white, 'white-lost')
    await ctx.step(players.black, 'black-won')
    await players.white.getByText('Qh4#').waitFor()
    await players.white.getByText('Queen d8 to h4, checkmate').waitFor()
    await overlay.getByRole('button', { name: 'See the final position' }).click()
    await overlay.waitFor({ state: 'detached' })
    await ctx.step(players.white, 'white-reviews-final-position')
    await players.white.getByRole('button', { name: 'New game' }).click()
    await players.white.getByRole('button', { name: 'Create game' }).waitFor()
    await ctx.step(players.white, 'white-back-home')
  },

  async rematch(ctx) {
    const players = await startGame(ctx)
    const viewer = await openGame(ctx, players.url, 'spectator-joins')
    await playLine(ctx, players, ['f2f3', 'e7e5', 'g2g4'])
    await title(players.black, 'Your move')
    await players.black.locator('[data-square="d8"]').click()
    await players.black.locator('[data-square="h4"]').click()
    await title(players.black, 'You won')
    const finished = players.black.url()
    await players.black.getByRole('dialog', { name: 'Game over' }).getByRole('button', { name: 'Rematch' }).click()
    await players.black.waitForURL((url) => url.href !== finished)
    await title(players.black, 'Your move')
    await ctx.step(players.black, 'winner-starts-rematch-as-white')
    const viewerOverlay = viewer.getByRole('dialog', { name: 'Game over' })
    await viewerOverlay.getByText('Black wins').waitFor()
    await viewerOverlay.getByRole('button', { name: 'Watch the rematch' }).waitFor()
    await ctx.step(viewer, 'spectator-sees-watch-the-rematch')
    const overlay = players.white.getByRole('dialog', { name: 'Game over' })
    await overlay.getByText('Your opponent wants a rematch.').waitFor()
    await ctx.step(players.white, 'loser-sees-rematch-offer')
    await overlay.getByRole('button', { name: 'Play rematch' }).click()
    await players.white.waitForURL(players.black.url())
    await title(players.white, 'Their move')
    await players.black.getByText('Online').waitFor()
    await play(players.black, 'e2', 'e4')
    await players.white.getByText('Pawn e2 to e4').waitFor()
    await ctx.step(players.white, 'loser-plays-black-in-rematch')
    await viewerOverlay.getByRole('button', { name: 'Watch the rematch' }).click()
    await viewer.waitForURL(players.black.url())
    await title(viewer, 'Black to move')
    await viewer.getByText('Pawn e2 to e4').waitFor()
    await ctx.step(viewer, 'spectator-watches-rematch')
  },

  async promotion(ctx) {
    const players = await startGame(ctx)
    await playLine(ctx, players, ['h2h4', 'g7g5', 'h4g5', 'h7h6', 'g5h6', 'f8g7', 'h6g7', 'g8f6'])
    await title(players.white, 'Your move')
    await players.white.locator('[data-square="g7"]').click()
    await players.white.locator('[data-square="h8"]').click()
    await players.white.getByRole('dialog', { name: 'Choose promotion piece' }).waitFor()
    await ctx.step(players.white, 'promotion-picker')
    await players.white.getByRole('button', { name: 'Promote to knight' }).click()
    await players.black.getByText('gxh8=N').waitFor()
    await ctx.step(players.black, 'black-sees-knight-promotion')
  },

  async check(ctx) {
    const players = await startGame(ctx)
    await playLine(ctx, players, ['e2e4', 'f7f6', 'd1h5'])
    await title(players.black, 'Your move')
    await players.black.locator('[data-square="g7"]').click()
    if (!(await hasMoveDot(players.black, 'g6'))) throw new Error('black in check selected g7 but g6 shows no dot')
    if (await hasMoveDot(players.black, 'e8')) throw new Error('king in check counted as a legal-move dot on e8')
    await ctx.step(players.black, 'black-in-check-blocks')
  },

  async resign(ctx) {
    const { white, black } = await startGame(ctx)
    const confirm = white.getByRole('alertdialog', { name: 'Resign this game?' })
    await white.getByRole('button', { name: 'Resign' }).click()
    await confirm.waitFor()
    await confirm.getByRole('button', { name: 'Keep playing' }).click()
    await confirm.waitFor({ state: 'detached' })
    await title(white, 'Your move')
    await ctx.step(white, 'keep-playing')
    await white.getByRole('button', { name: 'Resign' }).click()
    await confirm.waitFor()
    await ctx.step(white, 'resign-confirm')
    await white.getByRole('alertdialog').getByRole('button', { name: 'Resign' }).click()
    await title(white, 'You lost')
    await title(black, 'You won')
    await white.getByRole('dialog', { name: 'Game over' }).getByText('You resigned.').waitFor()
    await black.getByRole('dialog', { name: 'Game over' }).getByText('Your opponent resigned.').waitFor()
    await ctx.step(white, 'white-resigned')
    await ctx.step(black, 'black-won-by-resignation')
  },

  async spectator(ctx) {
    const { white, url } = await startGame(ctx)
    await play(white, 'e2', 'e4')
    const viewer = await openGame(ctx, url, 'spectator-view')
    await title(viewer, 'Black to move')
    await viewer.getByText('Pawn e2 to e4').waitFor()
    const onlineBadges = await viewer.getByText('Online', { exact: true }).count()
    if (onlineBadges !== 2) throw new Error(`spectator sees ${onlineBadges} Online badges, expected 2`)
    await viewer.locator('[data-square="e7"]').click()
    if (await hasMoveDot(viewer, 'e5')) throw new Error('spectator got legal-move dots')
    if (await viewer.getByRole('button', { name: 'Resign' }).count()) throw new Error('spectator sees Resign')
    await ctx.step(viewer, 'spectator-cannot-select')
  },

  async appearance(ctx) {
    const { white, black } = await startGame(ctx)
    const classicDark = await squareColor(white, 'a1')
    await white.getByRole('button', { name: 'Appearance' }).click()
    if (!(await isChecked(white, 'System')) || !(await isChecked(white, 'Classic'))) {
      throw new Error('a fresh browser should default to System color mode and the Classic board')
    }
    await white.getByRole('radio', { name: 'Dark', exact: true }).click()
    await white.getByRole('radio', { name: 'Caveman', exact: true }).click()
    await white.getByRole('list', { name: 'Caveman piece key' }).waitFor()
    await ctx.step(white, 'white-picks-dark-caveman')
    await white.keyboard.press('Escape')
    await white.getByRole('radiogroup', { name: 'Board theme' }).waitFor({ state: 'detached' })
    const themedDark = await squareColor(white, 'a1')
    if (!(await isDark(white)) || themedDark === classicDark) {
      throw new Error(`white dark ${await isDark(white)}, a1 ${themedDark} vs classic ${classicDark}`)
    }
    await ctx.step(white, 'white-board-caveman-dark')
    if ((await isDark(black)) || (await squareColor(black, 'a1')) !== classicDark) {
      throw new Error('appearance leaked to the other player, but it is per browser')
    }
    await ctx.step(black, 'black-keeps-classic-light')
    await white.reload()
    await connected(white)
    await title(white, 'Your move')
    if (!(await isDark(white)) || (await squareColor(white, 'a1')) !== themedDark) {
      throw new Error('appearance did not survive a reload')
    }
    await ctx.step(white, 'white-reload-keeps-appearance')
  },

  async 'not-found'(ctx) {
    const page = await newPlayer(ctx)
    await page.goto(`${ctx.base}/g/zzzzzzzzzz`)
    await connected(page)
    await title(page, 'Game not found')
    await ctx.step(page, 'not-found')
    await page.getByRole('button', { name: 'Start a new game' }).click()
    await page.getByRole('button', { name: 'Create game' }).waitFor()
    await ctx.step(page, 'back-home')
  },
}

async function run(name: string): Promise<boolean> {
  const stamp = new Date().toISOString().replace(/[:.]/g, '-')
  const out = resolve(import.meta.dirname, '../../../../.verify/evidence', `${stamp}-${name}`)
  mkdirSync(out, { recursive: true })
  const log: Array<{ n: number; label: string; url: string; file: string }> = []
  const browser = await launchBrowser()
  const ctx: Ctx = {
    browser,
    base,
    async step(page, label) {
      const n = log.length + 1
      const file = `${String(n).padStart(2, '0')}-${label}`
      await page.screenshot({ path: join(out, `${file}.png`) })
      writeFileSync(join(out, `${file}.aria.yml`), await page.locator('body').ariaSnapshot())
      log.push({ n, label, url: page.url(), file })
    },
  }
  let error: string | undefined
  try {
    await journeys[name](ctx)
  } catch (e) {
    error = e instanceof Error ? e.message : String(e)
    for (const [i, context] of browser.contexts().entries()) {
      for (const page of context.pages()) await ctx.step(page, `failure-player${i + 1}`).catch(() => {})
    }
  } finally {
    await browser.close()
  }
  writeFileSync(join(out, 'result.json'), JSON.stringify({ journey: name, base, ok: !error, error, steps: log }, null, 2))
  console.log(`${error ? 'FAIL' : 'ok'} ${name}${error ? `: ${error}` : ''}\n  evidence ${out}`)
  return !error
}

if (journeyName === 'list') {
  console.log(Object.keys(journeys).join('\n'))
} else {
  const names = journeyName === 'all' ? Object.keys(journeys) : [journeyName]
  const unknown = names.filter((n) => !journeys[n])
  if (unknown.length) {
    console.error(`unknown journey ${unknown.join(', ')}. Known: ${Object.keys(journeys).join(', ')}`)
    process.exit(2)
  }
  let ok = true
  for (const name of names) ok = (await run(name)) && ok
  process.exit(ok ? 0 : 1)
}
