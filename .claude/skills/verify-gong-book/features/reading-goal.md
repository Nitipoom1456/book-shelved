# Reading goal

"Down to N books or cm by a date", with a ring in the pile header and a weekly chart (YEY-47). Anyone can fill in the form; saving needs Lifetime.

## Sub-features

- `ring`: beside the height of every bought pile. `Set a goal for your pile` without a goal, `Pile goal, 54%` with one, `Pile goal reached` at the target. No ring on an empty pile without a goal, on a wish pile or on the shelf.
- `form`: `Shrink the pile`, `Books` or `Height`, the number, the date. A number that is not below the pile is refused.
- `paywall`: a free user's button reads `Set this goal with Lifetime`.
- `chart`: `N books to go`, then the pile per week with the dashed goal line. A tap or a drag on it reads one week.
- `reached` and `past`: `You made it` offers `Set a new goal`, which replaces the row. `The date has passed` offers `Pick a new date`, which keeps it.

## Driving it with drive.sh

Launch with `DEFINES=<file>` holding `{"DEV_ENTITLEMENT": "lifetime"}`, or switch `Lifetime (debug)` at the end of Settings.

- **Ring.** `$D tap 'Pile goal|Set a goal'`, then `$D wait 'to go|Shrink the pile'`.
- **Move it.** Set a goal one book below the pile, open a book, `$D tap 'Start reading'`, `$D back`: the ring says `Pile goal reached`.
- **A past to look at.** The demo books are all added at launch, so the chart starts as one dot. To see weeks: force-stop the app, copy the database out with `run-as`, set `books.added_at`, the events' `at` and `goals.created_at` back a few months, insert rows into `pile_snapshots` (`day` as `yyyy-mm-dd`, `books`, `centimeters`), checkpoint the WAL, copy the file back and remove `-wal` and `-shm`.
- **Proof.** `$D db "select target_kind, target_value, due_on, deleted_at, unsent from goals"` and `$D db "select * from pile_snapshots order by day desc limit 3"`: one row for today, equal to the header.
