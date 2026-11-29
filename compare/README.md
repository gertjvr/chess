# TypeScript versus Elixir: the same chess game twice

The game was built twice. The TypeScript app (React, react-chessboard, chess.js, a Cloudflare Worker and a Durable Object) was removed from the repo after the rewrite. Its last commit is `45e7a9d`, and its final deploy still serves `chess.gertjvr.com`. The Elixir app (Phoenix LiveView, Ash, AshSqlite, and an Elixir rules engine with no external chess library) is the app at the repo root. It ran at `chess-v2.gertjvr.com` on a k3s node behind a Cloudflare tunnel until it was taken down.

The question this folder answers: how much of each codebase's correctness does the compiler alone guarantee?

## Behaviour

Both apps pass the same browser journeys. `.claude/skills/verify-chess/scripts/drive.ts` drives each one in real Chrome as two or three players: invite and join, fool's mate, rematch with a spectator following, promotion, legal moves while in check, resign, spectating, appearance, and game not found. All nine passed against both apps before the TypeScript app was removed. The driver differs from the TS-only version in two places: it waits for a pending LiveView click before counting move dots, and it accepts a `.dark` class on any element.

The Elixir rules engine replaces chess.js. Perft node counts match the published values for the start position, Kiwipete and CPW positions 3 to 5. In 2,000 random games (439,375 moves), every move gave the same SAN, FEN, outcome and UCI as chess.js 1.4.0.

Differences a player can notice:

| Area | TypeScript | Elixir |
| --- | --- | --- |
| Moving | Click or drag. The move shows before the server confirms it. | Click only. The move shows after one server round trip. |
| Arrows | Right-click drag draws arrows. | None. |
| Identity | A per-game token in localStorage. Rematch copies the token to the new game. | One browser id in the signed, HttpOnly session cookie. Rematch needs no copying. |
| Appearance | localStorage per browser. | An Ash resource per browser id in SQLite. |
| First click | Works as soon as the page renders. | Works once LiveView has joined its socket. Over a slow link that takes a moment, and earlier clicks do nothing. |
| Move list scroll | A React effect scrolls to the newest move. | `flex-col-reverse` keeps the newest move in view, with no script. |
| Expiry | Durable Object alarm three days after the last write. | A sweeper process deletes games idle for three days, once an hour. |

Drag, arrows and the instant preview were left out on purpose. Each needs a client-side hook, and the brief was as little JavaScript as possible. The Elixir app ships 8 lines of custom JS, a clipboard copy.

## Code

Non-blank, non-comment lines:

| Area | TypeScript | Elixir |
| --- | --- | --- |
| Chess rules | chess.js library, plus 133 for game rules and protocol | 589 for the engine. Game rules are counted under server and domain. |
| Server and domain | 147 (Worker, Durable Object) | 374 (Ash resources, `Match`, commands, sweeper) |
| UI | 992, plus 468 of shadcn components | 1,068, which includes its own buttons, cards and badges |
| Board themes | 409 | 673 |
| Tests | 562 | 470 |

Structural differences:

- **No wire protocol in Elixir.** The TS app defines `ClientMsg`, `ServerMsg` and `PublicGameView` with zod so that seat tokens never reach the browser. In LiveView, state lives in the server process, so there is nothing to strip and no protocol to validate.
- **Stored facts versus stored status.** The TS record stores `status` next to the PGN and rederives it on each change. The Ash resource stores seats, UCI moves, resignation and the rematch link, and `Chess.Games.Match.status/2` derives the status every time, so a stored status can never disagree with the moves.
- **Concurrency.** A Durable Object handles one request at a time for each game. LiveView gives each viewer a process, so two players can act on one game at once. Every game update takes an optimistic lock on `version`, and `Chess.Games.command/2` reloads and retries when it loses.

## What the compiler catches

`compare/compile_check.exs` plants 15 matched bugs in both apps, one at a time, and runs only the compiler: `tsc -b` against `mix compile --warnings-as-errors --force`. Results are in [compile-results.md](compile-results.md), regenerated on every run.

TypeScript caught 15 of 15. Elixir 1.20 caught 8 of 15.

Elixir caught:

- A misspelled field on a pattern-matched struct (`move.captued`).
- An undefined function (`Match.positon/1`).
- A comparison between disjoint types (an atom against a string).
- A result pattern that can never match what the function returns.
- An invalid or missing component attribute in a template. LiveView checks these when it compiles.
- An Ash `accept` naming a missing attribute. Spark verifies the resource DSL at compile time.

Elixir missed:

- **Typos in closed sets of atoms that flow through LiveView assigns.** The UI reads `@status` and `@you` from the socket, which the checker treats as dynamic, so `:actve` and a new `:timeout` reason both compile.
- **Event names.** `phx-click="resing_confirm"` is a string, and nothing ties it to a `handle_event/3` clause. TS types the client message union.
- **Assigns in templates.** `@reviwing` compiles and raises `KeyError` at runtime.
- **nil.** Dropping the `is_binary(next)` guard on the rematch id compiles. TS flags `rematch` as possibly undefined.
- **Argument order across modules** when the arguments come from dynamic data.
- **Atom literals in Ash change functions.** Arguments come from `Ash.Changeset.get_argument/2`, which returns a dynamic value.

Two catches on each side are incidental. Elixir caught the missing argument only because the dropped variable became unused, since a four-argument `move_piece` exists while `promotion` is optional. TypeScript's first error for the misspelled state and the misspelled function is `noUnusedLocals`.

The rules engine shows how far Elixir can go when the code is written for the checker. Its subagent probed 20 caller mistakes. Guards on closed sets (`when color in [:white, :black]`) and return values built locally, not passed through from another module, raised the catch rate from 12 to 16. Struct field types stay invisible to Elixir 1.20, and `@spec` is ignored, so anything stored in a struct field or a LiveView assign is unchecked.

## Rerun

```sh
elixir compare/compile_check.exs          # needs a clean lib/; checks out 45e7a9d for the TS side
corepack pnpm drive all http://localhost:4000
mix test
```

`decisions.tsv` is the decision trail for the rewrite.
