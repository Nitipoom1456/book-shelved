---
name: verify-gong-book
description: Drive the real Gong Book Flutter app on a throwaway Android emulator with adb: launch a debug build with demo data, tap, drag and type the way a user does, and capture screenshots, UI dumps and database rows as proof. Use it to prove a change to the pile, desk, book detail, add-book or arrange flows works in the running app, not only in widget tests.
---

# Verify Gong Book in the real app

The harness is `drive.sh`, which sits next to this file. It controls a disposable Android emulator through `adb`.

- **Reading the screen.** Flutter's semantics labels show up as `content-desc` in `uiautomator` dumps, so you find elements by their English label, not by coordinates.
- **Platforms.** It runs on the owner's Mac and in Git Bash on Windows.
- **No iOS.** The iOS simulator is not covered: `simctl` can launch the app and take screenshots, but it cannot tap.

Run every command from the repo root:

```bash
D=.claude/skills/verify-gong-book/drive.sh
```

## Launch

```bash
$D launch
```

Launch does the following, in order:

1. Boots the AVD `Medium_Phone_API_36.1` as `emulator-5580` with `-read-only -no-snapshot-save`. Nothing the run does is saved back to the AVD, so the owner's own data on that AVD is safe.
2. Builds the debug APK with `make apk`, which reads `config/dev.json` if it exists.
3. Installs the APK.
4. Wipes the app's data on this throwaway instance only (`pm clear`).
5. Starts `MainActivity`.
6. Waits for the first-launch notifications sheet and taps `Not now`, so notifications stay off.
7. Waits until the `Main, bought pile` tab and the `N books waiting` count are on screen.

Because the database is empty, the debug build seeds the demo library (`lib/core/data/demo/demo_library.dart`). The starting state is:

- 25 books: 19 `dong`, 2 `reading`, 3 `finished`, 1 `dnf`.
- The desk shows `2 of 3`: `ความสุขของกะทิ` and `Project Hail Mary`.

**Ready** means launch printed `ready: emulator-5580, evidence in verification/evidence/<run>`.

**Timing.** The first build takes a few minutes. After that, launch takes about 20 s. Set `VERIFY_SKIP_BUILD=1` to reuse the APK already in `build/app/outputs/flutter-apk/`.

**Settings:**
- `VERIFY_KEEP_ASK=1` stops at the notifications sheet instead of tapping `Not now`, to drive the sheet itself (`Turn on notifications` opens the system dialog: `Allow` / `Don't allow`).
- `VERIFY_AVD` picks another AVD. List them with `emulator -list-avds`.
- `VERIFY_PORT` picks another even port.

**Isolation.** The instance is recorded in `verification/evidence/.instance`. Launch refuses to start if:
- that instance is still running, or
- `emulator-<port>` is already taken.

One run drives one instance. To run two side by side, give the second one its own `VERIFY_PORT`. They would still share `.instance`, so run them one after the other unless you change that.

Never drive another device or emulator: it holds someone's real data.

## Doctor

```bash
$D doctor
```

Doctor is read-only. Run it first whenever anything looks off. Each line prints `ok` or `FAIL`. It checks that:

- `adb` sees our serial;
- the emulator PID we recorded is alive;
- the app is installed, and it shows the install time against the APK's build time (an install older than the build means a stale app);
- `MainActivity` is in the foreground;
- the locale is English (all labels below are English);
- the UI dump has labelled Flutter nodes.

## Drive

Elements are found by **regex on their label**. To see every label on screen, with its center:

```bash
$D labels
```

A spine is labelled `<title>, <authors>`. A text field shows as `[field] <hint>`, or `[field] <hint> = <text>` once filled.

| Command | Does |
| --- | --- |
| `$D tap '<regex>'` | Taps the center of the first matching node. |
| `$D wait '<regex>' [seconds]` | Waits until a node matches (default 15 s). It exits non-zero if none does. Use it after every action, never `sleep`. |
| `$D type '<hint>' '<text>'` | Taps the text field with that hint, clears it, types, and reads the value back. Use ASCII only. |
| `$D long-drag '<from>' '<to>'` | Presses on `<from>`, holds for 700 ms (past the 450 ms lift), moves in 12 steps to `<to>`, then releases. |
| `$D swipe x1 y1 x2 y2 [ms]` | A plain swipe, for scrolling the pile. |
| `$D back` | Android back. |
| `$D hide-keyboard` | Hides the keyboard (and Gboard's stylus prompt) by sending back, but only while the keyboard is showing. Run it before tapping a button under a focused field. |
| `$D shot <name>` | Saves `<name>.png` and `<name>.xml` (the UI dump) in the run's evidence folder. |
| `$D db '<sql>'` | Copies `app_flutter/book_shelved.sqlite` (and any `-wal`/`-shm`/`-journal` file) through `run-as`, runs the query, and saves the copy and `query.txt` under `db-<time>/`. |

The tables are `books` (`id`, `title`, `authors`, `status`, `pile_id`, `sort_order`, `started_at`, `finished_at`, …), `piles` and `pile_scatter`.

**Labels to use.** These are the stable handles from `lib/core/l10n/arb/app_en.arb`:

| Area | Labels |
| --- | --- |
| Pile | `<name>, bought pile` / `<name>, wish pile` (tabs), `New pile`, `N books waiting`, `N books wanted`, `ON YOUR DESK`, `N of 3` |
| Pile actions | `Smash`, `Default`, `Shuffle`, `Re-arrange`, `Done`, `Add a book` |
| Detail | `Start reading`, `Finished it`, `Give up (DNF)`, `Back` |
| Add book | `Add manually`, `Scan ISBN`, `Onto the pile`, `Dismiss` |
| Notifications | `Not now`, `Turn on notifications`, `Open phone settings`, `NOTIFICATIONS`, `Pile anniversaries`, `Monthly summary`, `Wrapped is ready` |

The feature map in `features/` gives the journey for each feature.

## Evidence

Every run writes to `verification/evidence/<YYYYMMDD-HHMMSS>/`, which is gitignored and outside `build/`, so `flutter clean` does not delete it. Cleanup keeps it.

**A proof needs all of these:**
1. **The real user path.** Taps, drags and typing in the running app. Never repository calls, test-only routes, or `/dev/gallery`.
2. **Before and after.** `shot` the screen before the action and after it, so the change itself is visible.
3. **The side effect.** A `db` query that shows the row as the action left it, for example `status`, `started_at`, `pile_id` or `sort_order`. A screen alone is not proof that anything was saved.
4. **Your own eyes on the screenshots.** Open the PNGs and look at them. Labels can be right while the layout is broken.

The only external system is Google Books, which the add-book search calls. The verification uses the real API with the key from `config/dev.json`. There is no mock in the app, and the manual path needs no network.

## Cleanup

```bash
$D cleanup
```

Cleanup:
1. force-stops the app;
2. runs `adb -s emulator-5580 emu kill`;
3. waits for the PID recorded at launch to exit, and kills that PID only if it doesn't;
4. deletes `.instance`;
5. lists the evidence it kept.

Never kill emulators or `qemu` by name: the owner may have their own running.

Run cleanup after every run, including failed ones.

## Gotchas

- **Gboard's stylus prompt.** The first time a text field gets focus, Gboard shows "Try out your stylus" over the screen and swallows the typed text. This window is not in the UI dump. The prompt blocks taps while it is up: `hide-keyboard` clears it. `type` handles the typing side: it reads the field back, taps the prompt's Cancel (at 56 % across and 95 % down the screen), and retypes. If `type` still fails, `shot` and look.
- **No Thai input.** `adb shell input text` cannot type Thai. Use English titles. To check Thai rendering, use the seeded Thai books (`สี่แผ่นดิน`, `ข้างหลังภาพ`, …).
- **Covers can be missing.** Covers come from `covers.openlibrary.org`. With no network they are missing and the page shows a plain colored cover. That is not a bug in the change you are proving.
- **The pile never settles.** The pile sways forever, and the re-arrange jiggle repeats. Wait for a label, never for "idle".
- **Hidden spines.** Spines low in the pile can be off screen. `swipe` up (for example `$D swipe 540 1800 540 700 300`) and run `labels` again.
- **Debug only.** `run-as` (and so `db`) works only on the debug build that `launch` installs.
- **Windows.** On Windows, `drive.sh` finds `adb` and `emulator` under `%LOCALAPPDATA%/Android/Sdk` or `ANDROID_SDK_ROOT`. `sqlite3` comes from `platform-tools` when present. If it is missing, `db` leaves the copied database in the evidence folder and says so. The script sets `MSYS_NO_PATHCONV=1` so Git Bash leaves device paths alone. It was proven on the Mac only. The first Windows run should check `launch`, `db` and `cleanup` there.
