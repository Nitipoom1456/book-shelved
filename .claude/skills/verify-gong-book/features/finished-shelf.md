# Finished shelf

Finishing a book rings the gong, then a sheet asks for stars and a note, and the book flies from the desk up to the shelf (YEY-85). The shelf is the last page of the pile swipe: one wooden row per year finished, with DNF books lying at the end of their row.

## Sub-features

- `rate-and-shelve`: after `Finished it`, the `One more done` sheet takes 1 to 5 stars and a note. `Shelve it` saves both.
- `skip`: `Skip` saves nothing. The book is still finished and still goes to the shelf.
- `toast`: back on the pile, `<title> is on the shelf` shows for 4 s with `See shelf`.
- `open-shelf`: the `Shelf` tab in the pile switcher, the `N finished ›` link under the pile height, `See shelf`, or a swipe past the last pile.
- `dnf-back`: a resting book (label ends in `, Resting`) opens its detail, where `Keep reading` puts it on the desk and `Back to the pile` returns it to its pile.

## How to get to it (user POV)

- Tap a desk cover, then `Finished it`. The sheet rises about 0.7 s after the gong.
- Tap `Shelf` in the pile switcher to see the rows.

## Driving it with drive.sh

Preconditions: a fresh launch with the demo seed (desk `2 of 3`, 3 finished, 1 dnf).

- **Rate and shelve.** `$D tap '^Project Hail Mary'`, `$D wait '^Finished it$'`, `$D tap '^Finished it$'`, `$D wait 'One more done' 30`, `$D tap '^4 stars$'`, `$D type 'What stayed with you\?' 'Rocky forever'`, `$D hide-keyboard`, `$D tap '^Shelve it$'`. The pile reads `4 finished ›`.
- **Skip.** The same with `ความสุขของกะทิ` and `$D tap '^Skip$'`.
- **See the shelf.** `$D tap '^Shelf$'` and `$D wait 'finished \| '`. The header reads `N finished | 1 resting · since 2026`, and each year row reads `<year> | N finished`.
- **DNF back to the pile.** On the shelf, `$D tap 'Thinking, Fast.*Resting'`, `$D wait '^Back to the pile$'`, `$D tap '^Back to the pile$'`. Then `$D back`, `$D tap '^Main, bought pile'`: the pile reads one more book waiting.
- **Proof.** Before and after `shot`s, and `$D db "select title, status, rating, notes, finished_at, pile_id from books where status in ('finished','dnf') or title like 'Thinking%';"`.

## Gotchas

- `type` must match the whole hint, question mark included: `'What stayed with you\?'`. Its read-back can fail once the hint is gone even though the text went in: check the screenshot or the `notes` column.
- The toast lasts 4 s, which can be shorter than one `wait` poll on a busy machine. Prove the toast with a `shot` right after `Shelve it`, or by the `N finished ›` count.
- The flight to the Shelf tab takes 0.6 s; a `shot` rarely catches it.
