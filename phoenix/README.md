# Chess on Phoenix LiveView and Ash

The same two-player chess game as the TypeScript app at the repo root, rebuilt in Elixir. See `../compare/README.md` for how the two differ.

```sh
mise install            # Erlang 29 and Elixir 1.20 from ../mise.toml
mix setup               # deps, database, assets
mix phx.server          # http://localhost:4000
mix test
```

- `lib/chess/rules*` is the chess engine: legal moves, SAN, and every game-ending rule.
- `lib/chess/games*` is the Ash domain. `Game` stores seats, moves, resignation and the rematch link, and `Match` derives the status.
- `lib/chess/appearance*` stores each browser's colour mode and board theme.
- `lib/chess_web/live` holds the home and game LiveViews and the Appearance menu.
- `deploy/` deploys to the ideafix k3s node behind a Cloudflare tunnel. See `deploy/README.md`.
