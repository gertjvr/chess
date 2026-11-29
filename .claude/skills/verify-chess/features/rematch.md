# Rematch

After a game ends by checkmate, resignation, or a draw, either player can start a rematch. The server creates a new game with both players seated and colors swapped. The player who asked sees `Starting rematch…`, then goes there. The other player sees `Your opponent wants a rematch.` and a `Play rematch` button. Once a rematch exists, a spectator sees `Watch the rematch` instead of `New game`.

## Sub-features

- `rematch-start` sends the requester to the new game, playing the other color.
- `rematch-offer` shows the opponent the offer and `Play rematch`.
- `rematch-spectator` shows `Watch the rematch` to a spectator.

## How to get to it (user POV)

- Finish a game, then click `Rematch` in the `Game over` dialog or in the status card.

## Driving it with drive.ts

Preconditions:

- `doctor.sh` prints `ok`. The journey seats two players itself.

- **Rematch.** Run `drive.ts rematch`. Two players join and a spectator opens the link. Black wins by fool's mate and clicks `Rematch`. Black's URL changes and shows `Your move` as White. White's `Game over` dialog shows `Your opponent wants a rematch.`. White clicks `Play rematch`, reaches the same URL, and sees `Their move`. Black then plays `e2e4` and White's move list shows `Pawn e2 to e4`. Evidence `winner-starts-rematch-as-white.png`, `loser-sees-rematch-offer.png` and `loser-plays-black-in-rematch.png`.
- **Spectator.** The spectator's `Game over` dialog shows `Black wins` and `Watch the rematch` (evidence `spectator-sees-watch-the-rematch.png`). Clicking it reaches the rematch URL with `Black to move` and `Pawn e2 to e4` (evidence `spectator-watches-rematch.png`).

## Gotchas

- Colors swap relative to the old game, not by who won. A losing White who clicks `Rematch` plays Black. Only the winner-clicks path has a journey.
- A rematch after resign or a draw has no journey.
- Two players clicking `Rematch` at once must land in one game. The room serializes the request with `blockConcurrencyWhile`, but no journey races two clicks.
