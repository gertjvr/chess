# Chess

Two-player online chess. One player creates a game and shares the link. Whoever opens it takes the other side, and anyone after that watches.

Play at https://chess-v2.gertjvr.com. The app is Elixir, Phoenix LiveView and Ash. It runs on the ideafix k3s node behind a Cloudflare tunnel; see [`deploy/`](deploy/README.md).

## Develop

```sh
mise install            # Erlang and Elixir from mise.toml
mix setup               # deps, database, assets
mix phx.server          # http://localhost:4000
mix test
```

Browser journeys need Node only for Playwright:

```sh
corepack pnpm install
corepack pnpm drive all http://localhost:4000
```

## Layout

- `lib/chess/rules*` is the chess engine: legal moves, SAN, and every game-ending rule.
- `lib/chess/games*` is the Ash domain. `Game` stores seats, moves, resignation and the rematch link, and `Match` derives the status.
- `lib/chess/appearance*` stores each browser's colour mode and board theme.
- `lib/chess_web/live` holds the home and game LiveViews and the Appearance menu.
- `deploy/` deploys to the ideafix k3s node behind a Cloudflare tunnel.

## History

The game started as a TypeScript app on Cloudflare Workers. That version was removed after this rewrite, and its last commit is `45e7a9d`. [`compare/`](compare/README.md) records how the two stacks differ, including which bugs each compiler catches. `compare/compile_check.exs` reruns that comparison against `45e7a9d`.
