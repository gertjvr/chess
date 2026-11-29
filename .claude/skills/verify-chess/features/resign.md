# Resign

A player in an active game can resign after confirming. Both players then see the result.

## Sub-features

- `resign-confirm` opens a `Resign this game?` dialog with `Keep playing` and `Resign`.
- `resign-cancel` closes the dialog with `Keep playing` and leaves the game active.
- `resign-result` shows `You lost` to the resigner and `You won` to the opponent, both `by resignation`, and the `Game over` dialog says `You resigned.` or `Your opponent resigned.`.

## How to get to it (user POV)

- Choose `Resign` in the status card during an active game. It works on either player's turn.

## Driving it with drive.ts

Preconditions:

- `doctor.sh` prints `ok`.

- **Cancel.** Run `drive.ts resign`. White chooses `Resign`, then `Keep playing`. The dialog closes and White still shows `Your move`. Evidence `keep-playing.png`.
- **Resign.** White chooses `Resign` again, the `alertdialog` appears (evidence `resign-confirm.png`), and White confirms with its `Resign` button. White shows `You lost` and `You resigned.`, Black shows `You won` and `Your opponent resigned.`. Evidence `white-resigned.png` and `black-won-by-resignation.png`.

## Gotchas

- `Resign` is hidden while the game is `waiting`, after it ends, and for spectators, so a lone creator cannot resign.
