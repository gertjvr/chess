# Chess

Two-player online chess. One player creates a game and shares the link. Whoever opens it takes the other side, and anyone after that watches.

Play at https://chess-v2.gertjvr.com. The app is Elixir, Phoenix LiveView and Ash, in [`phoenix/`](phoenix/README.md). It runs on the ideafix k3s node behind a Cloudflare tunnel; see [`phoenix/deploy/`](phoenix/deploy/README.md).

The game started as a TypeScript app on Cloudflare Workers. That version was removed after the rewrite, and its last commit is `45e7a9d`. [`compare/`](compare/README.md) records how the two stacks differ, including which bugs each compiler catches. `compare/compile_check.exs` reruns that comparison against `45e7a9d`.

## Develop

```sh
mise install                       # Erlang and Elixir from mise.toml
cd phoenix && mix setup && mix phx.server
```

Browser journeys run from the repo root and need Node only for Playwright:

```sh
corepack pnpm install
corepack pnpm drive all http://localhost:4000
```
