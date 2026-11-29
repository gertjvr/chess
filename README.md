# Chess

Two-player online chess on Cloudflare. One player creates a game and shares the link. Whoever opens it takes the other side, and anyone after that watches.

Play at https://chess.gertjvr.com. Every push to `main` deploys there after CI passes.

## Develop

```sh
pnpm install
pnpm dev        # Vite + workerd on http://localhost:5173
pnpm test       # vitest over the game rules
pnpm typecheck  # client, worker, and scripts
pnpm smoke      # end-to-end check against a running `pnpm dev`
```

`pnpm smoke` takes an optional base URL: `pnpm smoke http://localhost:5173`.

## Deploy

```sh
pnpm run deploy   # vite build && wrangler deploy
```

Run `pnpm cf-typegen` after changing `wrangler.jsonc` to refresh `worker-configuration.d.ts`.

## Architecture

One Worker serves the React SPA through Workers Static Assets and handles `/api/*` first. `POST /api/games` mints a 10-character id and initialises a `GameRoom` Durable Object for it. `GET /api/games/:id/ws` upgrades to a WebSocket on that room, or returns 404 when the room has no game.

Each `GameRoom` keeps one `GameRecord` (PGN, seats, status) in its storage and uses the hibernatable WebSocket API, so idle games cost nothing. After every change it sends each socket its own `PublicGameView`, which never includes seat tokens. An alarm deletes the game three days after the last activity (`GAME_TTL_MS` in `worker/game-room.ts`).

The rules live in `src/shared/game.ts` as pure functions over `GameRecord`, backed by `chess.js`. The server is authoritative. The client uses the same module for legal-move hints and to show a move before the server confirms it. Moves are plain `{ from, to, promotion? }` values, so a computer opponent or hint engine can plug in later without touching the room.

Each browser keeps a per-game player token in `localStorage` under `chess:token:<id>`. The token is the seat, so reopening the link on the same browser resumes your side.
