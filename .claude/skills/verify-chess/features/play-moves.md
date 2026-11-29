# Play moves

On their turn a player selects a piece, sees legal targets, and moves. The opponent sees the move, the move list updates, and the game ends with a result when it is checkmate or a draw.

## Sub-features

- `move-click` moves by clicking the source square, then the target.
- `move-drag` moves by dragging a piece.
- `move-dots` shows legal-move dots for the selected piece.
- `move-promotion` opens a picker when a pawn reaches the last rank.
- `move-checkmate` ends the game with `You won` and `You lost`, and a `Game over` dialog over the board explains why and offers `New game` and `See the final position`.
- `move-list` shows each move in plain English (`Queen d8 to h4, checkmate`) with its SAN beside it in the `Moves` card.

## How to get to it (user POV)

- On the game page during your turn, click a piece, then a highlighted square.
- Drag a piece onto a target square.

## Driving it with drive.ts

Preconditions:

- `doctor.sh` prints `ok`. Each journey seats two players itself.

- **Checkmate.** Run `drive.ts fools-mate`. It plays `f2f3 e7e5 g2g4 d8h4` by clicks, waiting for `Your move` before each. Black shows `You won`, White shows `You lost`, and White's move list contains `Qh4#` and `Queen d8 to h4, checkmate`. The `Game over` dialog explains the checkmate to both sides. `See the final position` closes it, and `New game` returns home. Evidence `white-lost.png`, `black-won.png`, `white-reviews-final-position.png` and `white-back-home.png`.
- **Promotion.** Run `drive.ts promotion`. It plays `h4 g5 hxg5 h6 gxh6 Bg7 hxg7 Nf6`, then `g7h8`. The `Choose promotion piece` dialog appears, the driver chooses `Promote to knight`, and Black's move list shows `gxh8=N`. Evidence `promotion-picker.png` and `black-sees-knight-promotion.png`.
- **Dots.** Covered by `invite-join`.
- **Check.** Run `drive.ts check`. It plays `e2e4 f7f6 d1h5`, so Black is in check. Black selects `g7`, `g6` shows a dot, and the king's square `e8` does not. Evidence `black-in-check-blocks.png`.

## Gotchas

- `move-drag` has no journey. Click-to-move does not prove drag. Report it unverified.
- Draws (stalemate, threefold, insufficient, fifty-move) have no UI journey. The rules are covered by `src/shared/game.test.ts`, which is not a UI proof.
- After a move the mover's board updates at once, before the server confirms. Prove the move on the opponent's page.
