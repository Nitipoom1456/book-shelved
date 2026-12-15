# Notifications

The first launch asks once whether the user wants reminders. Settings shows the permission state, a switch per reminder type and the quiet hours. The reminders themselves come from sources that later tickets add (YEY-69 anniversaries, YEY-70 monthly, YEY-71 Wrapped).

## Sub-features

- `ask`: after the splash, a sheet offers `Turn on notifications` or `Not now`. It appears once.
- `allow`: `Turn on notifications` opens the Android permission dialog (`Allow` / `Don’t allow`).
- `not-now`: `Not now` closes the sheet for good. Settings then shows `Notifications are off` with `Turn on notifications`.
- `blocked`: after `Don’t allow`, Settings shows `Your phone has them turned off` with `Open phone settings`, which opens Android's notification page for the app.
- `resume`: coming back from the phone's settings re-reads the permission. The card goes away and the switches turn on.
- `types`: `Pile anniversaries`, `Monthly summary` and `Wrapped is ready` are on by default, and each can be turned off.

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

## Gotchas

- The permission dialog only exists on API 33 and up. Small_Phone (API 37) has it.
- `db` reads only SQLite, so it can't show notification settings. Use the DataStore file above.
- Delivery can't be verified until a source exists: with no sources, nothing is scheduled and no channels are created.
