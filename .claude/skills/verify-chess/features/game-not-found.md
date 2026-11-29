# Game not found

A link to a game that never existed or has expired shows a clear message and a way back to start a new game.

## Sub-features

- `missing-message` shows `Game not found`.
- `missing-home` returns home with `Start a new game`.
- `missing-expired` shows the same state after a game expires three days after its last state change (create, join, move, resign, or rematch).

## How to get to it (user POV)

- Open a `/g/<id>` link whose id is alphanumeric but unknown. A path that fails the route, such as `/g/abc-def` or `/nope`, shows the home page instead.
- Open an old link after the game expired.

## Driving it with drive.ts

Preconditions:

- `doctor.sh` prints `ok`.

- **Unknown id.** Run `drive.ts not-found`. It opens `/g/zzzzzzzzzz` and waits for `Game not found`. Evidence `not-found.png`.
- **Back home.** It chooses `Start a new game` and waits for `Create game`. Evidence `back-home.png`.

## Gotchas

- `missing-expired` has no journey. `Chess.Games.Sweeper` deletes games idle for three days, once an hour. `phoenix/test/chess_web/live/game_live_test.exs` proves an open page shows `Game not found` after a sweep; the browser path stays unverified.
