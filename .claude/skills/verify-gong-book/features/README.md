# Gong Book verification map

This folder is the maintained source for verifying what a Gong Book user can do on the Android emulator. Read this index first, then use the matching feature file as the recipe. When you add or change a user-facing flow, update its file here, or add a new one.

## Baseline preconditions

- **Fresh instance.** `drive.sh launch` has printed `ready`, and `drive.sh doctor` shows only `ok` lines.
- **Demo seed.** The app was just wiped, so the demo library is in place:
  - 19 `dong` books;
  - `ความสุขของกะทิ` and `Project Hail Mary` reading (desk `2 of 3`);
  - 3 `finished`, 1 `dnf`;
  - the `Main` pile in `defaultOrder`, with no scatter.
- **Own instance only.** Never drive an emulator this run did not start.

## Driving conventions

- **Find by label.** Find every element by its English label with `drive.sh tap|wait|long-drag '<regex>'`. Spines are labelled `<title>, <authors>`.
- **Wait, don't sleep.** After each action, `wait` for the label that proves the screen changed. The pile never stops animating.
- **Start clean.** Start each recipe from a fresh `launch` unless the recipe says it continues from another.

## Proof and skip reporting

- **What a proof holds.** Every proof needs:
  - a `shot` before and after the action;
  - a `db` query that shows the stored side effect.
- **Look at the images.** Open the PNGs, don't just check that they exist.
- **Record the entry point.** Note which entry point you drove (a button, a drag, or a semantic action) next to the evidence.
- **Unreachable paths.** When a path can't be reached, report the command you tried and the precondition that was missing. Don't count it as verified through another path.

## Features

| Feature | Covers | Driven when the skill was made (2026-12-14) |
| --- | --- | --- |
| [Pile and detail](./pile-and-detail.md) | The pile screen, counts and height, and a spine opening the book detail | yes |
| [Reading lifecycle](./reading-lifecycle.md) | Start reading, Finished it, Give up (DNF), desk full | Start reading only |
| [Desk drag](./desk-drag.md) | Lifting a spine onto the desk, putting a desk book back | yes, both directions |
| [Add a book](./add-book.md) | Manual entry, Google Books search, ISBN scan | manual only |
| [Arrange the pile](./arrange.md) | Shuffle, Default, Re-arrange, Smash, gathering from the floor | Shuffle and Smash |
| [Notifications](./notifications.md) | The first-launch ask, Settings permission card, reminder switches | all but delivery (2026-12-15) |
| [Buy online](./buy-online.md) | The store list on a wish, Buy again / as a gift on other books, the store region in Settings | yes (2026-12-22) |
| [Wrapped](./wrapped.md) | The December pill, the story slides, Share as an image, the archive in Settings | yes (2026-12-22) |
| [Finished shelf](./finished-shelf.md) | The rating sheet after Finished it, Skip, the toast, the shelf rows, a DNF going back to its pile | yes (2026-12-22) |
| [Explore](./explore.md) | The pill on a wish pile, swiping and the buttons, details, undo, the daily limit, the landing on leaving | yes (2026-12-22) |
| [My theme](./my-theme.md) | The theme picker, mixing a theme, a photo theme, the paywall on saving | yes (2026-12-23) |
| [Home screen widgets](./home-widgets.md) | The small and medium widgets: locked, filled, empty, their taps, midnight | yes (2026-12-23) |
| [Reading goal](./reading-goal.md) | The ring in the pile header, setting and changing a goal, the weekly chart, reached and past goals | yes (2026-12-23) |
| [Spine finishes](./spine-finishes.md) | A finish for one book, for a whole pile, the paywall on saving, a finish without Lifetime | yes, in English (2026-12-23) |
