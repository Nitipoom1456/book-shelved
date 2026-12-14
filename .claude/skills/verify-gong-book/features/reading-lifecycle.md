# Reading lifecycle

From a book's detail page the user starts reading it, which puts it on the desk. Later they finish it or give up on it. The desk holds at most 3 books.

## Sub-features

- `start-reading`: `Start reading` moves a `dong` book to the desk (`reading`, with `started_at` set).
- `finish`: `Finished it` marks a reading book `finished`, with `finished_at` set. The gong celebration (YEY-72) is not built yet.
- `give-up`: `Give up (DNF)` marks it `dnf`.
- `desk-full`: with 3 books on the desk, Start reading is disabled.

## How to get to it (user POV)

- Tap a spine in the pile, then the detail's `Start reading` button.
- Tap a desk cover, then `Finished it` or `Give up (DNF)`.

## Driving it with drive.sh

Preconditions:

- A fresh launch with the demo seed. The desk is `2 of 3`.

- **Start reading.** Run `$D tap '^The Road, Cormac'`, `$D wait '^Start reading$'`, `$D tap '^Start reading$'` and `$D wait '^Finished it$'`. The detail shows `On your desk since <date>`.
- **See it on the desk.** Run `$D back` and `$D wait '^3 of 3$'`. The desk lists `The Road, Cormac McCarthy`, and the pile reads `18 books waiting`.
- **Desk full.** Open another pile book, for example `$D tap '^Piranesi, Susanna'`. Expect `Start reading` to be disabled, with a desk-full message: `Your desk holds 3 books. Finish one or put it back first.`
- **Finish.** Run `$D tap '^Project Hail Mary, Andy'`, `$D wait '^Finished it$'`, `$D tap '^Finished it$'`. Expect `Finished <date>`.
- **Proof.** Before and after `shot`s, and `$D db "select title, status, started_at, finished_at from books where title in ('The Road','Project Hail Mary');"`.

## Gotchas

- Only Start reading was driven when this map was written. Driving Finish, Give up and Desk full for the first time may surface label differences. Fix the recipe when it does.
- A disabled button is still in the dump. Check the screenshot, or check that the tap changed nothing in `db`.
