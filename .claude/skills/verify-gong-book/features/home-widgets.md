# Home screen widgets

A small widget with the book that has waited longest, and a medium one with the default pile (YEY-48). Lifetime only: a free phone shows a lock and opens the paywall.

## Sub-features

- `locked`: `Unlock with Lifetime` on both; a tap opens the paywall.
- `book`: title and `N days in the pile` on the cover color; a tap opens that book.
- `pile`: the picture, `N cm tall` and `N books waiting`, the same numbers as the pile header; a tap opens the app on Main, also from Wishlist or a detail page.
- `midnight`: the day number goes up without opening the app.

## Driving it on the emulator

`drive.sh` drives only the app. The home screen is plain `adb`: `uiautomator dump` sees the launcher and the widgets' texts.

- **Add one.** Home, long-press an empty spot, `Widgets`, search `Gong` (cancel Gboard's stylus prompt), open `Gong Book`, tap a preview, then `Add`. The second widget may land on the next home page.
- **Fill it.** `Lifetime (debug)` at the end of Settings. It is off again whenever the process dies.
- **Cold tap.** Home, `am kill com.filloft.gongbook`, then tap. Not `force-stop`: Android then switches the widgets off until the app is opened.
- **Change it.** Start reading a book, go home: the count drops at once.
- **Dark and Thai.** `cmd uimode night yes`; `cmd locale set-app-locales com.filloft.gongbook --locales th-TH`, then open the app once.
- **Midnight.** `settings put global auto_time 0`, then `cmd alarm set-time <ms>` to a little after 01:00 the next day. The alarm is inexact, so Android may hold it for up to an hour after midnight. `dumpsys alarm | grep -A2 SCHEDULED_UPDATE` shows the next one.
