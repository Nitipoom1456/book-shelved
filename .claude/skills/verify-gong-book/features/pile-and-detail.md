# Pile and detail

The home screen shows your unread books as a pile of spines, with its height in cm, the count of books waiting, and the desk above it. Tapping a spine opens that book's detail page.

## Sub-features

- `pile-summary`: the header shows `N cm tall` and `N books waiting`.
- `pile-desk-count`: the desk shows `N of 3` and its books.
- `pile-open-detail`: tapping a spine opens `/book/:id`, with the title, author, pages and days in the pile.
- `detail-back`: Back returns to the pile. A back swipe from either edge previews the pile first.

## How to get to it (user POV)

- Open the app. The pile is the home screen.
- Tap any spine in the pile, or any cover on the desk.

## Driving it with drive.sh

Preconditions:

- A fresh launch with the demo seed.

- **Read the pile.** Run `$D labels`. `YOUR PILE`, `54 cm tall`, `19 books waiting`, `ON YOUR DESK` and `2 of 3` are listed, followed by the spines.
- **Open a book.** Run `$D tap '^The Road, Cormac'`, then `$D wait '^Start reading$'`. The labels show `The Road | Cormac McCarthy · 287 pages` and `In the pile for 0 days`.
- **Go back.** Run `$D back`, then `$D wait '^YOUR PILE$'`.
- **Swipe back.** Predictive back needs gesture navigation (`adb -s emulator-5580 shell settings get secure navigation_mode` prints `2`). Press at the edge with `input motionevent DOWN 3 1200`, then move in several steps (`MOVE 60`, `180`, `300`, `420`; one big jump sends no progress), take a `shot`, then `UP`. The pile shows through and the cover turns with the finger. Moving back to the edge before `UP` cancels.
- **Proof.** Run `$D shot pile` before and `$D shot detail` after the tap. Also run `$D db "select title, status, page_count from books where title='The Road';"`, which should show `dong` and `287`.

## Gotchas

- Days in the pile count from `purchased_at`, or `added_at` when there is none. Demo books with a purchase date show real ages, for example `The Three-Body Problem` at 513 days. Books with no purchase date, such as `The Road`, read `0`.
- Spines further down the pile may be off screen. Swipe the pile up and run `labels` again.
- Covers load from openlibrary.org. Without network the detail shows a plain colored card.
