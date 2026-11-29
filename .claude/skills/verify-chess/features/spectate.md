# Spectate

Anyone who opens a game link after both seats are taken watches live with White at the bottom. They see whose move it is but cannot move or resign.

## Sub-features

- `spectate-view` shows `White to move` or `Black to move`, the move list, and both players' `Online`/`Offline` badges. At the end it shows `White wins`, `Black wins`, or `Draw`.
- `spectate-readonly` gives no selection, no dots, no `Resign` button, and no `Rematch` button. Following a rematch is in [Rematch](./rematch.md).

## How to get to it (user POV)

- Open a `/g/<id>` link after two players have joined.

## Driving it with drive.ts

Preconditions:

- `doctor.sh` prints `ok`.

- **Watch.** Run `drive.ts spectator`. Two players join, White plays `e2e4`, then a third context opens the link and shows `Black to move`, `Pawn e2 to e4` in the move list, and two `Online` badges. Evidence `spectator-view.png`.
- **Read only.** The spectator clicks `e7`. `e5` gets no legal-move dot and there is no `Resign` button. Evidence `spectator-cannot-select.png`.

## Gotchas

- The no-dots check is only meaningful because `invite-join` proves the same check finds dots for a player. Keep both.
- Opening the link in the creator's own context makes you that player again, not a spectator. Use a fresh context.
