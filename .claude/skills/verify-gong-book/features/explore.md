# Explore

Cards of suggested books. Right puts the book on the wish pile, left skips it, up says the user already owns it.

## Sub-features

- `explore-entry`: the `Find new books` pill beside a wish pile's count; an empty wish pile has a `Swipe for books` button instead.
- `explore-swipe`: a drag past 35 % of the card, a fling, or the `Skip`, `Have it` and `Want it` buttons. The header counts `N of 12 left today`.
- `explore-details`: a tap on the card opens the cover, year, pages and blurb with the same three choices.
- `explore-undo`: `Undo` in the toast (4 s) or in the header. It removes the added book and gives the swipe back.
- `explore-duplicate`: `Want it` or `Have it` on a book in the library opens the duplicate sheet (see [Add a book](./add-book.md)).
- `explore-limit`: after 12 swipes a card says `12 more to swipe tomorrow`.
- `explore-land`: leaving Explore drops the last wished book onto the wish pile.
- `explore-genres`: with fewer than 3 books the page asks for three genres first.

## Driving it with drive.sh

Preconditions: a fresh launch with the demo seed. The seed wish pile is empty, so the first visit starts from the button.

- **Open it.** `$D tap '^Wishlist'`, `$D wait '^Swipe for books$'`, `$D tap '^Swipe for books$'`, `$D wait 'left today'`.
- **Swipe.** Drag the card with `$D swipe 400 1100 1000 1100 400` (right), `$D swipe 700 1100 80 1100 400` (left), `$D swipe 540 1300 540 500 400` (up), or tap a button.
- **Undo.** `$D tap '^Undo$'`; the count goes back up.
- **Land.** `$D back`, then `$D wait 'wanted'`.
- **Proof.** Before and after `shot`s, and `$D db "select title, direction, reason from explore_swipes; select title, status, pile_id from books order by added_at desc limit 3;"`.

## Gotchas

- Cards come from the real Google Books API. Without a key or network the starter list and saved cards are dealt under an `Offline` banner. `adb -s emulator-5580 shell cmd connectivity airplane-mode enable` turns the network off on our own instance.
- The genre picker needs fewer than 3 books, so the demo seed never shows it. It is covered by widget tests.
