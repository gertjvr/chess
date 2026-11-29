# Rematch

After a game ends, either player can start a rematch. The server creates a new game with both players seated and colors swapped. The player who asked goes there at once. The other player sees `Your opponent wants a rematch.` and a `Play rematch` button. A spectator sees `Watch the rematch`.

## Sub-features

- `rematch-start` sends the requester to the new game, playing the other color.
- `rematch-offer` shows the opponent the offer and `Play rematch`.
- `rematch-spectator` shows `Watch the rematch` to a spectator.

## How to get to it (user POV)

- Finish a game, then click `Rematch` in the `Game over` dialog or in the status card.

## Driving it with drive.ts

Preconditions:

- `doctor.sh` prints `ok`. The journey seats two players itself.

- **Rematch.** Run `drive.ts rematch`. Black wins by fool's mate and clicks `Rematch`. Black's URL changes and shows `Your move` as White. White's `Game over` dialog shows `Your opponent wants a rematch.`. White clicks `Play rematch`, reaches the same URL, and sees `Their move`. Black then plays `e2e4` and White's move list shows `Pawn e2 to e4`. Evidence `winner-starts-rematch-as-white.png`, `loser-sees-rematch-offer.png` and `loser-plays-black-in-rematch.png`.

## Gotchas

- `rematch-spectator` has no journey. Report it unverified.
- Two players clicking `Rematch` at once must land in one game. The room serializes the request with `blockConcurrencyWhile`, but no journey races two clicks.
