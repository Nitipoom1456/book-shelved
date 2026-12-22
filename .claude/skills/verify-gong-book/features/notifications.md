# Notifications

The first launch asks once whether the user wants reminders. Settings shows the permission state, a switch per reminder type and the quiet hours. Reminders come from sources: anniversaries (YEY-69) and the monthly summary (YEY-70) so far; Wrapped (YEY-71) comes later.

## Sub-features

- `ask`: after the splash, a sheet offers `Turn on notifications` or `Not now`. It appears once.
- `allow`: `Turn on notifications` opens the Android permission dialog (`Allow` / `Don’t allow`).
- `not-now`: `Not now` closes the sheet for good. Settings then shows `Notifications are off` with `Turn on notifications`.
- `blocked`: after `Don’t allow`, Settings shows `Your phone has them turned off` with `Open phone settings`, which opens Android's notification page for the app.
- `resume`: coming back from the phone's settings re-reads the permission. The card goes away and the switches turn on.
- `types`: `Pile anniversaries`, `Monthly summary` and `Wrapped is ready` are on by default, and each can be turned off.
- `anniversary`: every `dong` book gets a reminder 100 days after it joined the pile (bought date, else added date), at 1 year, then every year. Several on one day make one notification that opens the pile. It is sent at the hour the app is usually opened (after five opens), else 19:00. A book that leaves the pile loses its reminder at once.
- `monthly`: on the 1st at 09:00 (or the usual open hour, if later and before 22:00), a summary of the month before: books added, books finished, and how much the pile height changed. A month with nothing added or finished sends nothing. Tapping it opens `/month/<yyyy-mm>`, a sheet with the same numbers and a bar of the height change.

## How to get to it (user POV)

- Launch the app with fresh data: the sheet appears once the splash is gone.
- Tap the gear at the top right of the pile, then look under `NOTIFICATIONS`.

## Driving it with drive.sh

Preconditions:

- `VERIFY_KEEP_ASK=1 $D launch` to stop at the sheet. A plain `launch` taps `Not now` for you.

- **Ask.** `$D shot` the sheet, then `$D tap '^Turn on notifications$'`. The system dialog is not Flutter, so `labels` misses it. Find its buttons with `adb -s <serial> shell uiautomator dump`: the ids are `permission_allow_button` and `permission_deny_button`.
- **Blocked.** Deny, then `$D tap 'Settings'` and `$D wait '^Open phone settings$'`. Tapping it brings up `com.android.settings/.Settings$AppNotificationSettingsActivity` (see `dumpsys activity activities`). Turn on `All Gong Book notifications` there and press back. Then `$D wait '^Pile anniversaries'` shows the switches checked.
- **Types.** `$D tap '^Monthly summary'`, force-stop and start the app, then reopen Settings. The `checked` attribute in the UI dump stays `false`.
- **Proof.** The permission comes from `adb shell dumpsys package com.filloft.gongbook | grep POST_NOTIFICATIONS`. The stored choice is in DataStore, not SQLite: `adb exec-out run-as com.filloft.gongbook cat files/datastore/FlutterSharedPreferences.preferences_pb`, then `strings` on it to see `notifications_access` and `notifications_off`.
- **Anniversaries.** Allow notifications, then read `notifications_pending` from the same DataStore file: each entry is `anniversary:<book id>:100d|<n>y` (or `anniversary:<yyyy-mm-dd>` for a grouped day) with its time in UTC ms. Match the ids with `$D db "select title, purchased_at, added_at from books where id in (...)"`. The demo library has three in the next 30 days from 22 Dec 2026: ปีศาจ (5y, 24 Dec), Piranesi (100d, 9 Jan), Clean Code (5y, 20 Jan). Start reading one and read the file again: its entry is gone. `notifications_opens` keeps the last 14 app opens as `<ms>:<hour>`.
- **Monthly.** `notifications_pending` holds `monthly:<yyyy-mm>` for the month before the next 1st, when that month had activity. The demo library adds every book on its first launch, so after a fresh launch the next month counts them all as added. The sheet can only be opened by tapping the notification (the app takes no deep links), so the emulator can't show it before the 1st.

## Gotchas

- The permission dialog only exists on API 33 and up. Small_Phone (API 37) has it.
- `db` reads only SQLite, so it can't show notification settings. Use the DataStore file above.
- The emulator clock can't be moved without root, so a delivered notification and its tap are not proven here; the scheduled list is.
