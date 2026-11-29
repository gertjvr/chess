# Resign

A player in an active game can resign after confirming. Both players then see the result.

## Sub-features

- `resign-confirm` opens a `Resign this game?` dialog with `Keep playing` and `Resign`.
- `resign-result` shows `You lost` to the resigner and `You won` to the opponent.

## How to get to it (user POV)

- Choose `Resign` in the status card during an active game.

## Driving it with drive.ts

Preconditions:

- `doctor.sh` prints `ok`.

- **Resign.** Run `drive.ts resign`. White chooses `Resign`, the `alertdialog` appears (evidence `resign-confirm.png`), and White confirms with its `Resign` button. White shows `You lost` and Black shows `You won`. Evidence `white-resigned.png` and `black-won-by-resignation.png`.

## Gotchas

- `Keep playing` has no journey. Cancelling is unverified.
- `Resign` is hidden while the game is `waiting`, so a lone creator cannot resign.
