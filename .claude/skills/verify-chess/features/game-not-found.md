# Game not found

A link to a game that never existed or has expired shows a clear message and a way back to start a new game.

## Sub-features

- `missing-message` shows `Game not found`.
- `missing-home` returns home with `Start a new game`.
- `missing-expired` shows the same state after a game expires three days after its last move.

## How to get to it (user POV)

- Open a mistyped `/g/<id>` link.
- Open an old link after the game expired.

## Driving it with drive.ts

Preconditions:

- `doctor.sh` prints `ok`.

- **Unknown id.** Run `drive.ts not-found`. It opens `/g/zzzzzzzzzz` and waits for `Game not found`. Evidence `not-found.png`.
- **Back home.** It chooses `Start a new game` and waits for `Create game`. Evidence `back-home.png`.

## Gotchas

- `missing-expired` has no journey. The TTL is `GAME_TTL_MS` in `worker/game-room.ts` (three days). Proving it means a build with a short TTL, which is not the shipped artifact. Report it unverified.
