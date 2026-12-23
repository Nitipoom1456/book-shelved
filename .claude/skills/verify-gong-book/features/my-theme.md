# My theme

A theme the person makes (YEY-45): a background and colors mixed freely, or a photo. The editor is free to play with; saving needs Lifetime.

## Sub-features

- `picker`: `Settings › THEME` ends with `Make your own`. Once a theme is saved there is a `My theme` tile too, and the last one reads `Edit my theme`.
- `mix`: `Mix` has a row of backgrounds (`Still`, `Aurora`, `Rain`, `Dust`, `Snow`) and a row of colors named after the themes. The whole page is the preview.
- `photo`: `Photo` picks from the library. The photo turns into a blurred, darkened background, the colors come from it, and `Accent color` shifts the accent.
- `paywall`: a free user's button reads `Use this theme with Lifetime` and opens the paywall. Back returns to the same mix.
- `locked`: without Lifetime a saved theme shows Paper, and its tile reads `Needs Lifetime` and opens the paywall.

## Driving it with drive.sh

Launch with `DEFINES=<file>`, a JSON file holding `{"DEV_ENTITLEMENT": "free"}`. `Lifetime (debug)` in Settings switches it for the run; every start is free again, which is a quick way to see `locked`.

- **Picker.** `$D tap 'Settings'`, scroll down to `THEME`, then swipe the row of tiles to the left (`$D swipe 900 1750 100 1750 200`, twice).
- **Mix.** `$D tap 'Make your own'`, `$D tap '^Dusk$'`. `Snow` and `Christmas` are at the end of their rows: swipe the row first. `^Rain$` is in both rows, and `tap` takes the background.
- **Photo.** Put a picture on the device first: `adb push x.png /sdcard/Pictures/`, then the `MEDIA_SCANNER_SCAN_FILE` broadcast. After `Choose a photo`, tap a picture and then `Done`: the system picker needs both.
- **Proof.** Nothing is in SQLite. The theme is `theme_custom` in DataStore (`adb exec-out run-as com.filloft.gongbook cat files/datastore/FlutterSharedPreferences.preferences_pb | strings`). `run-as com.filloft.gongbook ls app_flutter/themes app_flutter/covers` shows exactly one photo in `themes` after saving a photo theme, and nothing left over in `covers`.
- **Missing photo.** Delete the file in `app_flutter/themes`, restart, and turn Lifetime on: the colors stay and the background is flat.
