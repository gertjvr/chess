---
name: verify-chess
description: Launch the Chess web app (React SPA plus Cloudflare Worker and GameRoom Durable Object) locally in workerd and drive it in real Chrome as two or three players with Playwright, capturing screenshots and ARIA snapshots as proof. Use after any change to the client, the worker, or the game rules, before claiming a user-facing behavior works.
---

# Verify Chess

The user surface is the web UI at `/` (create a game) and `/g/<id>` (play, watch). The browser talks to the Worker over `POST /api/games` and a WebSocket at `/api/games/<id>/ws`. A real proof drives that UI with separate browser contexts, one per player, because each player's identity is a token in that context's localStorage.

There is a second, API-only check, `pnpm smoke <base-url>` (`scripts/smoke.ts`). It proves the server protocol, not the UI. Use it for worker-only changes and in addition to this skill, never instead of it for UI claims.

All helpers live in `.claude/skills/verify-chess/scripts/` and run from the repo root. Port defaults to `4173`.

## Launch

```sh
.claude/skills/verify-chess/scripts/launch.sh 4173
```

It installs deps, runs `pnpm build`, and starts `vite preview --port 4173 --strictPort`, which serves the production build inside local workerd with the Durable Object. It refuses if the port is taken or this port already has a running instance. Ready means it prints `ready http://localhost:4173 (pid N)`, which happens only after `doctor.sh` passes. Logs are in `.verify/run/build-4173.log` and `.verify/run/preview-4173.log`.

There is no seed data. Every journey creates its own game, so an empty `.wrangler/state` is a usable start.

Isolation. Two instances can run side by side on different ports. They share the Durable Object store in `.wrangler/state`, which is harmless because each game has its own random id. Never drive an instance whose pidfile you did not create. Never drive production (`https://chess.gertjvr.com`) with these journeys unless the user asks, since they create real games.

## Doctor

```sh
.claude/skills/verify-chess/scripts/doctor.sh 4173
```

Read-only. It passes only if the pidfile exists, that pid is alive and owns the port, `/` serves `<title>Chess</title>`, the worker answers `404` for an unknown game, and no file in `src/` or `worker/` is newer than the build. It prints the commit and `+dirty` for uncommitted changes. Run it first whenever anything looks off. A `stale` failure means rerun cleanup and launch, because `vite preview` serves the last build, not your edits.

## Drive

```sh
corepack pnpm exec tsx .claude/skills/verify-chess/scripts/drive.ts <journey|all|list> [base-url]
```

Journeys are defined in one table in `drive.ts`. Each one maps to a feature file in `features/`.

| Journey | Proves |
| --- | --- |
| `invite-join` | Create as White, second player joins by link, both see the right turn, Black's board is flipped, legal-move dots appear |
| `fools-mate` | Click-to-move over four plies, checkmate shows `You won` and `You lost` plus the `Game over` dialog, move list shows `Queen d8 to h4, checkmate` and `Qh4#`, `New game` returns home |
| `rematch` | After checkmate the winner clicks `Rematch` and lands in a new game as White, the loser sees `Your opponent wants a rematch.`, clicks `Play rematch` and plays Black, a spectator clicks `Watch the rematch` and follows |
| `check` | While in check, the blocking move shows a dot and the checked king's square does not |
| `promotion` | The promotion picker opens and choosing a knight shows `gxh8=N` to the opponent |
| `resign` | `Keep playing` cancels the confirm dialog, then resigning shows `You lost` and `You won` with `You resigned.` and `Your opponent resigned.` |
| `spectator` | A third visitor sees `Black to move`, the move list, both players `Online`, gets no move dots, has no Resign button |
| `appearance` | Picking `Dark` and `Caveman` restyles that browser's page and board, survives a reload, and leaves the opponent's page unchanged |
| `not-found` | Unknown game id shows `Game not found`, and `Start a new game` returns home |

Stable handles used by the driver, in the order to prefer them:

- Board squares are `[data-square="e2"]`. Click the source square, then the target. A legal-move target is a child element with `data-move-target="quiet"` or `"capture"`. Never match the inline `radial-gradient`, because the check highlight uses one too.
- Home uses `getByRole('radio', { name: 'White' | 'Black' | 'Random' })` and `getByRole('button', { name: 'Create game' })`.
- Game status titles are exact text, not headings: `Waiting for your opponent`, `Your move`, `Their move`, `White to move`, `Black to move`, `You won`, `You lost`, `White wins`, `Black wins`, `Draw`, `Game not found`.
- Buttons: `Copy invite link`, `Resign`, `New game`, `See the final position`, `Rematch`, `Play rematch`, `Watch the rematch` (inside the `dialog` named `Game over`, also in the status card), and inside `alertdialog` named `Resign this game?` the buttons `Resign` and `Keep playing`. The promotion picker is a `dialog` named `Choose promotion piece` with buttons `Promote to queen|rook|bishop|knight`.
- End-of-game buttons are rendered twice, in the `Game over` dialog and in the status card. Scope them to the dialog, and remember role names match by substring, so `Rematch` also matches `Play rematch` and `Watch the rematch` unless `exact: true`.
- Opponent badge text: `Online`, `Offline`, `Not joined`.
- The header `Appearance` button opens radio groups `Color mode` (`Light`, `Dark`, `System`) and `Board theme` (`Classic`, `Futuristic`, `Caveman`, `Medieval`). Preferences live in localStorage `chess:preferences` per browser context.

The same journeys drive the Phoenix rewrite in `phoenix/`: run `mix phx.server` there and pass `http://localhost:4000`, or `https://chess-v2.gertjvr.com` for the deployed copy. The driver waits for a LiveView page to join its socket after each load and for pending clicks to settle, because LiveView draws state after a server round trip. Both waits pass at once on the TypeScript app.

To add a journey, add an entry to the `journeys` table, wait on observable text, not sleeps, and call `ctx.step(page, '<label>')` after each meaningful action. Then add or update the matching feature file. Set `HEADED=1` to watch the browser.

The driver uses installed Google Chrome (`channel: 'chrome'`) and falls back to Playwright's bundled Chromium. If both are missing, run `corepack pnpm exec playwright install chromium`.

## Evidence

Each journey run writes `.verify/evidence/<timestamp>-<journey>/`:

- `NN-<label>.png` is the screenshot of the page that acted or observed.
- `NN-<label>.aria.yml` is the ARIA snapshot of the same page.
- `result.json` records `ok`, the error, the base URL and each step.

On failure the driver screenshots every open player page as `failure-playerN`. The CLI prints the evidence path. Cite that path in your report.

Proof standards:

- Drive the real user path through the UI. Do not post to `/api/games` or open sockets yourself to set up a UI claim.
- Capture the action and the state it produced on both players' pages. A move is proven when the opponent's page shows it, not when the mover's page does.
- Before trusting a negative assertion such as "spectator sees no dots", show the same check passing positively elsewhere. `invite-join` does this for dots.
- Mocks are never needed. The whole stack runs locally.

## Cleanup

```sh
.claude/skills/verify-chess/scripts/cleanup.sh 4173
```

It kills only the pid in `.verify/run/preview-4173.pid` and its children, then removes the pidfile. It never kills by process name. A `pkill -f "vite preview"` misses the real command line, which is the full `vite.js` path, and could hit someone else's server. Evidence under `.verify/evidence/` is kept. `.verify/` is gitignored. Run cleanup after every run, including failed ones.

## Full run

```sh
V=.claude/skills/verify-chess/scripts
$V/launch.sh 4173 && $V/doctor.sh 4173 && corepack pnpm exec tsx $V/drive.ts all; $V/cleanup.sh 4173
```

The feature map is in [features/README.md](features/README.md).
