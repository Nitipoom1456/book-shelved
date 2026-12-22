# Arrange the pile

The action bar under the desk changes the pile's order:
- **Default** stacks by how long each book has waited.
- **Shuffle** randomises the order.
- **Re-arrange** lets the user drag books up or down.
- **Smash** knocks the pile over onto the floor and saves where each book landed.
- **Shaking the phone** wobbles the pile, and a hard shake smashes it (Settings › Motion › Shake to smash).

## Sub-features

- `arrange-shuffle`: `Shuffle` sets the pile to custom order with a new `sort_order` for every stacked book, and clears any scatter.
- `arrange-default`: `Default` goes back to dong-age order, clears `sort_order`, and clears the scatter.
- `arrange-smash`: `Smash` scatters the pile with physics. The positions are saved in `pile_scatter`, and `Smash` is disabled while the pile is scattered.
- `arrange-shake`: a hard shake smashes the pile like `Smash`. With `Shake to smash` off it only wobbles, and `pile_scatter` stays empty.
- `arrange-rearrange`: `Re-arrange`, then drag books, then `Done` saves the new order. Tapping a book on the floor gathers it back.

## How to get to it (user POV)

- On the pile, tap `Smash`, `Default`, `Shuffle` or `Re-arrange` in the bar under the desk.

## Driving it with drive.sh

Preconditions:

- A fresh launch with the demo seed (the `main` pile in `defaultOrder`, no scatter).

- **Shuffle.** Run `$D shot before-shuffle`, `$D tap '^Shuffle$'`, then `$D shot after-shuffle`. Run `$D db "select order_mode from piles where id='main';"`, which shows `custom`. `$D db "select count(*) from books where pile_id='main' and status='dong' and sort_order is not null;"` shows `19`.
- **Smash.** Run `$D tap '^Smash$'`, wait about 8 s for the books to land, then `$D shot smashed`. Run `$D db "select count(*) from pile_scatter;"`, which shows `19`.
- **Shake.** The emulator fuses its accelerometer into a linear acceleration sensor, so console writes shake the phone. Each write takes about 60 ms, so this loop is 4 pulses of 28 m/s² in about 250 ms, a hard shake:
  ```bash
  ADB=~/Library/Android/sdk/platform-tools/adb
  for i in 1 2 3 4 5 6 7 8; do for a in 28 0 -28 0; do $ADB -s emulator-5580 emu sensor set acceleration $a:9.8:0; done; done
  ```
  Then `pile_scatter` holds `19`. To check the setting, tap `^Default$`, open `^Settings$`, swipe up, tap `Shake to smash`, go `back`, shake again: `pile_scatter` stays `0`. A light shake (amplitude about 10) only wobbles, which a screenshot rarely catches.
- **Default.** Run `$D tap '^Default$'`. Then `order_mode` is `defaultOrder`, and `pile_scatter` is empty.
- **Re-arrange.** Run `$D tap '^Re-arrange$'` and `$D wait '^Done$'`. Move a book with `long-drag` from one spine to another, then `$D tap '^Done$'`. Check the order with `$D db "select title, sort_order from books where pile_id='main' and status='dong' order by sort_order desc;"`.

## Gotchas

- Only Shuffle, Smash and the shake were driven when this map was written.
- The re-arrange jiggle never stops. Wait for `Done`, never for idle.
- `Move up` and `Move down` are custom semantics actions. `adb` can't trigger them, so drag instead.
- After Smash, the pile view is replaced by the floor. Spine labels come from the scatter view, so run `labels` again before tapping.
- Shuffling right after moving a book to or from the desk can lose the shuffle. This is a suspected bug that `verify-pile-sync` is meant to check, but TLC has not run yet. It is a timing race, so don't expect to reproduce it by hand.
