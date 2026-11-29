# Create and invite

A player picks a color, creates a game, and lands on its page waiting for an opponent. A friend who opens the same link takes the other color and the game starts for both.

## Sub-features

- `create-color` chooses `White`, `Random`, or `Black` (in that order) before creating. `Random` is selected by default.
- `create-waiting` shows `Waiting for your opponent`, the `Invite a friend` card, and `Not joined` for the opponent. The invite card disappears once someone joins.
- `invite-join` seats the second visitor in the open color and starts the game for both.
- `invite-orientation` flips the board for the Black player.
- `invite-copy` copies the game URL with `Copy invite link`, which reads `Copied` for two seconds.

## How to get to it (user POV)

- Open `/`, pick a color in `Your color`, choose `Create game`.
- Open a `/g/<id>` link someone shared. Any browser context without a token for that game takes the open seat, including the creator's own private window.

## Driving it with drive.ts

Preconditions:

- `doctor.sh` prints `ok`.

- **Create.** Run `drive.ts invite-join`. It picks `White`, chooses `Create game`, and waits for `/g/<id>` with `Waiting for your opponent`. Evidence `02-creator-waiting.png` shows the invite card.
- **Join.** A second context opens the same URL. White shows `Your move` and the badge `Online`. Black shows `Their move`.
- **Orientation.** The driver asserts Black's `h1` square renders above `a8`. Evidence `05-black-board-flipped.png`.
- **Dots.** White selects `e2` and `e4` must show a legal-move dot. Evidence `06-white-legal-move-dots.png`.

## Gotchas

- `invite-copy` has no journey. Clipboard writes need a granted clipboard permission in the context. Report it unverified until a journey covers it.
- `Black` and `Random` creation have no journey. The `White` path does not prove them. Clicking `Create game` without choosing a color creates a `Random` game.
- A failed create shows `Could not create a game. Try again.`. No journey forces that failure.
- The creator alone is in `waiting`, so the board is not interactive yet. A check for dots before the second player joins proves nothing.
