---
name: verify-pile-sync
description: Model-check the pile's database rules and the PileCubit's async writes with TLA+ (TLC). Use when a change touches book status changes, the desk limit, piles, scatter (Smash), Shuffle / Default / Re-arrange, PileCubit, the desk drag, BookDetailCubit status actions, or the Drift version, and before trusting that such a change keeps the pile consistent.
---

# Verify pile sync

`verification/pile_sync/PileSync.tla` is a small TLA+ model of three things working together:

- the Drift repositories (`DriftBookRepository`, `DriftPileRepository`)
- Drift's transaction queue and query streams
- the `PileCubit`, which acts on the last stream values it received, and those can lag the database

TLC explores every order in which these steps can happen, within the bounds below.

The model covers one device. It does not cover account sync (`lib/core/sync/`): rows a pull writes, soft deletes, or two devices together breaking `DeskLimit`. `test/core/sync/` tests those.

## What it promises

Each property is checked on every reachable state.

| Property | In plain words | Harm if broken |
| --- | --- | --- |
| `DeskLimit` | At most `deskCapacity` (3) books are `reading`. | The desk overflows and the 3-book rule is gone. |
| `LegalTransitions` | A status only changes along `canTransitionTo`, plus add (`none`→`wish`/`dong`) , `deleteWish` (`wish`→`deleted`), `undoAdd` (`wish`/`dong`→`deleted`) and `readAgain` (`finished`→`dong`). | For example, a wish book reaches the desk, or a finished book comes back without `readAgain`. |
| `KindMatchesPile` | A `wish` book is in the wish pile. Every other live status is in the dong pile. | A book shows up in the wrong pile kind. |
| `ScatterOnlyStacked` | A saved Smash position (`pile_scatter` row) only exists for a book that is stacked in that pile. | A book that left the pile comes back at its old floor spot. |
| `ReorderNeverRejected` | A `reorder` that `PileCubit` sends is never refused for listing the wrong books. | Shuffle or Re-arrange is silently lost: the screen shows the new order, then snaps back. |
| `SaveScatterNeverRejected` | A `saveScatter` that `PileCubit` sends is never refused. | The Smash positions are silently not saved, and the action bar stays disabled until the pile page is rebuilt. |

The last two are **known findings** (see below). `check.sh` runs them separately and expects them to fail until the code is fixed.

## Run it

```bash
verification/check.sh
```

The script:

- **Needs** `java` (JDK 11 or newer) and `curl`. It runs in Git Bash on Windows.
- **Downloads** the pinned `tla2tools.jar` into `verification/.tools/` (gitignored) and checks its SHA-256.
- **Prints** the covered files that changed since the sync commit.
- **Runs** TLC three times. The result of each run is written to `verification/pile_sync/<config>.out`.

| Exit code | Meaning |
| --- | --- |
| `0` | `PileSync` passes, and every known finding still reproduces. |
| `1` | `PileSync` found a violation, or TLC did not finish. Read the `.out` file. |
| `2` | A known finding no longer reproduces. It was fixed, so promote it (see below). |

Run time is not measured yet. Do not raise `MaxQueue` or `MaxInbox` in a routine run.

## When to run it

Run it after any change to a file in the coverage record, and before you open a PR that touches one. If `check.sh` lists changed files, the model may no longer describe the code. Read the diff and mirror each change in the model before you trust a pass. Then move the sync commit forward, as described below.

## Read a result with /statechart

Read every TLC result with the pstack `/statechart` skill (`/pstack:statechart` in Claude Code). On a violation, it tells the shortest path to the bad state as plain steps. On a pass, it draws how the system moves between states. Name its output in the code's words: "the user drops book b1 on the desk, the `watchPile` stream has not re-emitted yet, the user taps Shuffle…".

## Real bug or modeling error?

Before you call a counterexample a bug, check that every step in the trace can happen in the app:

1. **Each action maps to code.** Use the table below. If a step uses an action the UI does not offer in that state, the model is too loose. For example, the model allows `StartReading` while `rearranging`, but pile spines are not liftable then (`liftable: !rearranging` in `pile_view.dart` and `scatter_view.dart`). Fix the guard in the model, not the property.
2. **Each `Commit*` action does exactly what the Dart transaction does.** That includes which exceptions it throws. An `Exception` (`DeskFull`, `InvalidStatusTransition`, `BookNotFound`, `NotAWish`, `PileNotFound`, `WrongPileKind`) is handled, and is modeled as `Refused`. An `ArgumentError` from `reorder` or `saveScatter` is an `Error`. The cubit's `on Exception` catch lets it through, and `.ignore()` at the call site swallows it. The model records it in `rejected`, and the cubit's follow-up write (for example `clearScatter` after `reorder`) never runs.
3. **The trace stays inside the assumptions** listed below.

If all three hold, it is a real bug. Report it with the trace in the code's words. Do not weaken the invariant, and do not change product code unless the user asks.

## Coverage

```coverage
sync-commit: 1de01e0735051914fceca82e8bbbe58876e4ddda
covers: lib/core/data/book.dart lib/core/data/data_exceptions.dart lib/core/data/drift/drift_book_repository.dart lib/core/data/drift/drift_pile_repository.dart lib/core/data/drift/pile_queries.dart lib/core/data/drift/tables.dart lib/bootstrap.dart lib/features/pile/pile_cubit.dart lib/features/pile/pile_state.dart lib/features/pile/pile_page.dart lib/features/pile/widgets/pile_view.dart lib/features/pile/widgets/desk.dart lib/features/pile/scatter/scatter_view.dart lib/features/pile/drag/desk_drag.dart lib/features/book_detail/book_detail_cubit.dart lib/features/explore/explore_cubit.dart pubspec.lock
```

`check.sh` reads this block. Move `sync-commit` forward only after you have read every covered change since the old commit, and confirmed that the model describes the code at the new commit. Use a commit on `main`: PRs are squash-merged, so branch commits disappear. If you add a covered file, add it to `covers:`. In `pubspec.lock`, only the `drift` version matters.

| Model action | Code |
| --- | --- |
| `CommitChangeStatus` | `DriftBookRepository.changeStatus` (desk check and `deleteScatterOfBook` inside the transaction; a `wish` row goes through `_markBought`) |
| `CommitMarkBought`, `BoughtIntoMain` | `DriftBookRepository.markBought` / `_markBought` (default target `Pile.defaultId`) |
| `CommitAddBook` | `DriftBookRepository.addBook` (status from the pile's kind) |
| `CommitDeleteWish` | `DriftBookRepository.deleteWish` |
| `CommitUndoAdd` | `DriftBookRepository.undoAdd`. The model takes back any stacked book; the code also refuses one that was ever started (`AddNotUndoable`), so the model allows more than the app does. |
| `CommitReorder` | `DriftPileRepository.reorder` (`ArgumentError` unless the ids are exactly `stackedBookIds`) |
| `CommitSaveScatter` | `DriftPileRepository.saveScatter` (`ArgumentError` unless every id is stacked in the pile) |
| `CommitClearScatter`, `CommitResetOrder` | `DriftPileRepository.clearScatter`, `resetOrder` |
| `StackedIn`, `CanTransitionTo`, `DeskCapacity` | `stackedIn` in `pile_queries.dart`, `BookStatus.canTransitionTo`, `deskCapacity` |
| `FetchPile`, `FetchDesk`, `FetchScatter` | The re-query that Drift runs for `watchPile`, `watchDesk`, `watchScatter` after a write that changes their tables |
| `PileChanged`, `DeskChanged`, `ScatterChanged` | `PileCubit._pileChanged`, the `watchDesk` listener, `PileCubit._scatterChanged` (clears `smashFrom` only on non-empty positions) |
| `Shuffle`, `DefaultOrder` | `PileCubit.shuffle` (`reorder`, then `clearScatter`), `PileCubit.defaultOrder`, both behind `canArrange` |
| `StartRearranging`, `Gather`, `DoneRearranging` | `PileCubit.startRearranging`, `gather`, `doneRearranging` (`reorder`, then `saveScatter` when something was gathered) |
| `Smash`, `Scattered`, `FullyScattered` | `PileCubit.smash` / `smashFrom`, `PileCubit.scattered` called from `ScatterView.onSettled` (on every settle, not only once), `PileState.fullyScattered` |
| `StartReading`, `PutBack` | `PileCubit.startReading` (desk drag and the spine's semantic action; checks `state.deskFull`), `PileCubit.putBack` (desk drag and `Desk`'s action; also offered while re-arranging) |
| `DetailChangeStatus`, `AddBook`, `MarkBought`, `DeleteWish`, `UndoAdd` | Other screens: `BookDetailCubit.startReading` / `finish` / `giveUp`, the add-book sheet, `ExploreCubit` (adds from a swipe and takes the last one back), the wish actions |
| `Resume` | The cubit's code after an `await` that issues the next write |

## Assumptions and scope

**Atomicity and ordering.** A Drift `transaction` is one indivisible step. Transactions and stream re-queries run one at a time, in the order the app issues them. The basis in drift 2.35.4:

- `_StatementBasedTransactionExecutor.ensureOpen` in `engines.dart` holds the parent's lock until the transaction is done (`await _done.future`).
- `Lock` in `utils/synchronized.dart` is a FIFO chain.
- `bootstrap.dart` opens one connection (`driftDatabase`), and the remote isolate server queues transactions in `_executorBacklog`.

Re-check this when the `drift` version changes.

**Bounds:**
- 4 books (enough to fill a 3-book desk with one left over).
- One dong pile (`main`) and one wish pile (`wishlist`).
- At most 2 pending database steps (`MaxQueue`).
- At most 1 undelivered result per stream (`MaxInbox`).
- Symmetry over books.

A pass covers these bounds only.

**Left out:**
- Sort order values and `PileOrderMode` (the model checks which books, not their order).
- `PileFlight` and the arriving or landing animation.
- Piles other than the two defaults.
- `EntitlementService` caps.
- The wish pile's own scatter.
- Notes, rating and spine color.
- The `BookDetailCubit`'s own view. Other screens may send any status change for any live book: the repository decides.
- Drift may deliver more intermediate snapshots than the model's coalesced re-queries.

## Changing the model when the code changes on purpose

1. Mirror the Dart change in the matching action, using the table above. Keep one Drift transaction as one action. Split a cubit method at every `await` into separate actions (see `Resume`).
2. Run `verification/check.sh`.
3. If the change was meant to fix a known finding and that finding now passes (exit `2`):
   - Move its invariant into the `INVARIANTS` list in `PileSync.cfg`.
   - Delete its `*Finding.cfg`.
   - Remove its name from the `for finding in` loop in `check.sh`.
4. Update the coverage block and the table above.

## Known findings

None are confirmed yet: TLC has not run. `check.sh` stops with a checksum mismatch until `TLA_SHA256` holds the real SHA-256 of `tla2tools.jar` v1.7.4. Fill it in from the first download, after checking it against the release.

The two `*Finding.cfg` runs encode suspected bugs found by reading the code:

- **Reorder race.** The user drops a book on the desk, or puts one back, then taps Shuffle (or Done after Re-arrange) before `watchPile` re-emits. `PileCubit` sends `reorder` with the old list of books. `DriftPileRepository.reorder` throws `ArgumentError`. `_save` catches only `on Exception`, and `.ignore()` swallows the error. Nothing is saved, `clearScatter` never runs, and the next stream value snaps the pile back.
- **Scatter race.** `ScatterView.onSettled` fires `PileCubit.scattered` with the books in a stale `state.pile` after one of them went to the desk. `saveScatter` throws `ArgumentError`, which is swallowed the same way. If this happens right after Smash, `smashFrom` is never cleared, so Smash, Default, Shuffle and Re-arrange stay disabled until the pile page is rebuilt.

When TLC runs:
- **If a finding reproduces:** replace its bullet with the counterexample in the code's words, from `/statechart`.
- **If it does not reproduce:** say so, and either delete the finding config or fix the model.
- **Either way:** check whether `PileSync` passes, and record the run time.
