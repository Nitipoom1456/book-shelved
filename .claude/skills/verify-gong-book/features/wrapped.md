# Wrapped

A story of the reading year (YEY-24): slides with progress bars, a big number on each, and a Share pill that sends the slide as a 1080 × 1920 image. Only finished, added, dong and dnf books count; wishes never do.

## Sub-features

- `pill`: in December the pile header shows `Wrapped <year>` next to `Settings`. Outside December it is gone, unless the build has `--dart-define=FORCE_WRAPPED=true`.
- `story`: `/wrapped/<year>`. Tap the right two thirds for the next slide, the left third for back. Hold to pause, swipe down or `Close` to leave. Slides move on by themselves every 6 s, except under reduce motion or with TalkBack on.
- `share`: `Share` opens the system share sheet with a PNG of the slide, no chrome, "Gong Book · Wrapped <year>" at the bottom.
- `archive`: `Settings › WRAPPED › Your Wrapped years` lists years with books added or finished, newest first. This year shows only in December, with a `New` badge.
- `empty`: a year with nothing added or finished says `Nothing to wrap yet` and has no Share.

## How to get to it (user POV)

- In December: tap `Wrapped 2026` at the top right of the pile.
- Any time: `Settings`, scroll to `WRAPPED`, `Your Wrapped years`, then a year.

## Driving it with drive.sh

The demo seed adds every book on the day it runs, and finishes or gives up four of them that day, so 2026 has every slide. The emulator takes the host's date: outside December build with `flutter build apk --debug --dart-define-from-file=config/dev.json --dart-define=FORCE_WRAPPED=true` and launch with `VERIFY_SKIP_BUILD=1` (not tried yet: the first run was in December).

- **Hold the slides still.** Each drive command takes about as long as a slide (6 s), so the story moves on between commands. On this throwaway instance only, turn on reduce motion first: `adb -s emulator-5580 shell settings put global animator_duration_scale 0` (also `transition_animation_scale` and `window_animation_scale`). Slides then wait for a tap, which also proves the reduce-motion path. The instance is read-only, so nothing is kept.
- **Open.** `$D tap '^Wrapped 2026$'`, `$D wait 'Still in the pile'`, `$D shot story-1`.
- **Next and back.** Slides are buttons for TalkBack: `$D tap 'Next slide'`, `$D wait 'Money in the pile'`; `$D tap 'Previous slide'`, `$D wait 'Still in the pile'`. With animations on and no tap, the slide moves on in 6 s: `$D wait 'Money in the pile' 10`.
- **Share.** `$D tap '^Share$'`, then the Android chooser comes up (`dumpsys activity activities | grep topResumedActivity` shows `com.android.intentresolver/.ChooserActivityLauncher`) with a preview of the image. `$D shot share-sheet`, `$D back`. The PNG share_plus wrote is in the app cache: `adb exec-out run-as com.filloft.gongbook ls cache/share_plus` lists `gong-book-wrapped-2026-<slide>.png`; pull it with `adb exec-out run-as com.filloft.gongbook cat cache/share_plus/gong-book-wrapped-2026-<slide>.png > wrapped.png` and check `file wrapped.png` says 1080 x 1920.
- **Archive.** `$D tap 'Close'`, `$D tap 'Settings'`, `$D swipe 540 1800 540 700 300`, `$D tap 'Your Wrapped years'`, `$D wait '^2026'`, `$D shot archive`.
- **Proof.** Wrapped stores nothing. The proof is the screenshots, the chooser activity and the pulled PNG's size. Run `$D db 'select status, count(*) from books group by status'` to tie the numbers on the slides to the library.
