# Add a book

The `Pile it on` button opens the Add a book sheet. From there the user searches Google Books, scans an ISBN, or types the book in by hand, then confirms it onto a pile.

## Sub-features

- `add-manual`: `Add manually` → Title (required), Author, Pages, ISBN, Price paid, Bought on, Pile → `Onto the pile`.
- `add-search`: typing in `Title, author or ISBN` searches Google Books; a result opens the confirm step.
- `add-scan`: `Scan ISBN` opens the camera barcode scanner.
- `add-title-required`: saving with an empty title shows `Give the book a title.`

## How to get to it (user POV)

- On the pile, tap `Pile it on`. Its semantics label is `Add a book`.

## Driving it with drive.sh

Preconditions:

- A fresh launch with the demo seed (19 books waiting).

- **Open the sheet.** Run `$D tap '^Add a book$'` and `$D wait '^Add manually$'`.
- **Manual entry.** The search field takes focus, and the keyboard (with Gboard's stylus prompt on a fresh emulator) blocks taps. Run `$D hide-keyboard`, then `$D tap '^Add manually$'` and `$D wait '^Onto the pile$'`.
- **Fill it in.** Run `$D type 'Title' 'Verify Book'` and `$D type 'Author' 'Verifier Bot'`. The labels show `[field] Title = Verify Book`.
- **Save.** Run `$D hide-keyboard`, then `$D tap '^Onto the pile$'` and `$D wait '^Verify Book'`. The pile reads `20 books waiting`.
- **Search.** Run `$D type 'Title, author or ISBN' 'Project Hail Mary'`, then wait for a result label.
- **Proof.** Before and after `shot`s, and `$D db "select title, authors, status, pile_id, purchased_at from books where title='Verify Book';"`, which should show `dong` in `main`.

## Gotchas

- Gboard's "Try out your stylus" prompt shows up on every fresh launch. While it is up, it blocks taps, which is why the recipe runs `hide-keyboard` before each button. `type` taps the prompt's Cancel and retypes if the text did not land.
- `adb` cannot type Thai. Use ASCII titles.
- Search uses the real Google Books API with the key in `config/dev.json`. Without a key or network, it shows `Couldn't reach Google Books.` That is the network, not the change.
- The emulator has no real camera, so `Scan ISBN` can't be driven. Report it as unreachable.
- Only the manual path was driven when this map was written: cold, from a fresh launch, with drive.sh only.
