# Appearance

Each browser picks its own color mode and board theme from the `Appearance` button (a palette icon) in the header of the home and game pages. The choice is saved in that browser, survives a reload, and is never sent to the server, so two players in one game can see different themes.

## Sub-features

- `appearance-color-mode` is the `Color mode` radio group: `Light`, `Dark`, `System` (default). Dark toggles the `dark` class on `<html>`. `System` follows `prefers-color-scheme`.
- `appearance-board-theme` is the `Board theme` radio group: `Classic` (default), `Futuristic`, `Caveman`, `Medieval`. Each theme changes the square colors, the piece art, and the legal-move target color.
- `appearance-legend` shows a `<Theme> piece key` list (King to Pawn) under the group for `Futuristic` and `Caveman`, whose pieces are not standard shapes.
- `appearance-persist` saves both choices on the server against the browser id in the session cookie, and renders them in the first HTML response.
- `appearance-cross-tab` updates other tabs of the same browser through the `storage` event.

## How to get to it (user POV)

- On `/` or `/g/<id>`, click the palette icon at the top right, then pick a color mode and a board theme.

## Driving it with drive.ts

Preconditions:

- `doctor.sh` prints `ok`. Playwright contexts start with `colorScheme: 'light'` and a fresh cookie jar, so `System` means light.

- **Appearance.** Run `drive.ts appearance`. Two players join. White opens `Appearance`, the driver asserts `System` and `Classic` are checked, then picks `Dark` and `Caveman` and waits for `Caveman piece key` (evidence `white-picks-dark-caveman.png`). After the popover closes, White's `<html>` has `dark` and `[data-square="a1"]` has a different computed `background-color` than Classic (`white-board-caveman-dark.png`). Black's page stays light and Classic (`black-keeps-classic-light.png`). White reloads and still has dark and the Caveman colors (`white-reload-keeps-appearance.png`).

## Gotchas

- The board has no `data-theme` attribute. Assert a theme by the computed `background-color` of an unhighlighted square, such as `a1` before any move. Last-move, selection, and check highlights override the square color.
- `appearance-cross-tab`, the `Futuristic` and `Medieval` themes, and `System` following an OS change have no journey. Report them unverified.
- Theme choice changes every screenshot. A journey that compares images must reset or set `chess:preferences` first.
