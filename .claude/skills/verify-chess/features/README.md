# Chess verification map

This directory is the maintained source for verifying what Chess users can do. Read this index, then use the matching feature file as the recipe. Every journey named here exists in `../scripts/drive.ts`.

## Baseline preconditions

- Launch with `../scripts/launch.sh 4173` and require `../scripts/doctor.sh 4173` to print `ok`.
- No seed data. Each journey creates its own game.
- Each player is a separate browser context. Never reuse one context for two players, because the player's identity is a browser id in that context's session cookie.
- Never drive an instance this run did not launch, and never drive production unless asked.

## Driving conventions

- Run journeys with `corepack pnpm drive <journey>` from the repo root.
- Prefer `[data-square]`, ARIA roles and names, and exact status text over CSS classes or coordinates.
- Wait for status text such as `Your move` before acting. The server is authoritative and state arrives over the LiveView socket.

## Proof and skip reporting

- A proof names the journey, the base URL, and the evidence directory the driver printed.
- A move or result is proven on the other player's page, not only on the actor's page.
- Report an entry point that has no journey yet as unverified. Do not count a different entry point as covering it.

## Feature entry contract

Each feature file starts with an H1 and one paragraph of user-visible behavior, then exactly four H2 sections in order: `Sub-features`, `How to get to it (user POV)`, `Driving it with drive.ts`, `Gotchas`.

## Features

- [Create and invite](./create-and-invite.md) covers choosing a color, creating a game, the waiting state, and a friend joining by link.
- [Play moves](./play-moves.md) covers click-to-move, legal-move dots, promotion, checkmate, and the move list.
- [Resign](./resign.md) covers the confirm dialog and the result on both sides.
- [Spectate](./spectate.md) covers a third visitor's read-only view.
- [Game not found](./game-not-found.md) covers unknown or expired game links.
- [Rematch](./rematch.md) covers starting a rematch after a game ends, the opponent joining it, and a spectator following it.
- [Appearance](./appearance.md) covers the per-browser color mode and board theme menu.
