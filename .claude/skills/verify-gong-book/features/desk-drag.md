# Desk drag

The user can lift a spine out of the pile and drop it on the desk to start reading. They can also drag a desk cover back down into the pile to put it back.

## Sub-features

- `drag-to-desk`: holding a pile spine for 450 ms lifts it; dropping it on the desk makes it `reading`.
- `drag-back`: dragging a desk cover onto the pile makes it `dong` again.
- `drag-desk-full`: dropping onto a full desk is refused, and the book flies home.

## How to get to it (user POV)

- Press and hold a spine, then drag it up onto `ON YOUR DESK`.
- Press and hold a desk cover, then drag it down onto the pile.

## Driving it with drive.sh

Preconditions:

- A fresh launch with the demo seed. The desk is `2 of 3`.

- **To the desk.** Run `$D long-drag '^The Road, Cormac' '^ON YOUR DESK$'` and `$D wait '^3 of 3$'`. The desk lists `The Road, Cormac McCarthy`.
- **Back to the pile.** Run `$D long-drag '^The Road, Cormac' '^Deep Work, Cal'` and `$D wait '^2 of 3$'`. The label now matches the desk cover first, because the desk is above the pile.
- **Desk full.** Fill the desk, then `long-drag` another spine onto `ON YOUR DESK`. The count stays `3 of 3`, and `db` shows the book still `dong`.
- **Proof.** Before and after `shot`s, and `$D db "select title, status from books where title='The Road';"` after each drop.

## Gotchas

- A plain `swipe` never lifts a spine. It needs the hold, which `long-drag` gives with 700 ms.
- `long-drag` aims at the first node whose label matches. When the same book is both on the desk and in the pile, make the regex specific, or check `labels` first.
