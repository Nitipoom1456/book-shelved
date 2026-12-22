# Buy online

A book opens in an online bookstore (YEY-35). The stores are a config list in `lib/core/stores/book_store.dart`: Naiin, SE-ED, Kinokuniya Thailand and Shopee (Thailand), Amazon and Bookshop.org (global). A link searches by ISBN when the book has one and the store has an ISBN template, else by title and first author.

## Sub-features

- `wish`: a wish's detail page shows `BUY ONLINE` under `Bought it`, one row per store.
- `own`: any other book has a `Show menu` button (three dots) at the top right. `Buy again / as a gift` opens a sheet with the same rows.
- `region`: the stores of the region come first. The region follows the device (Thai language or a TH country means Thailand) until `Settings › BUY ONLINE › Store region` picks one.
- `open`: a row opens the store's app if it is installed, else the browser. A link that can't open shows `Couldn't open <store>.`

## How to get to it (user POV)

- Tap a spine to open the detail page, then the three dots at the top right.
- For a wish: `Add a book › Add manually` on the `Wishlist` pile, type a title, `Onto the pile`, then tap its spine.

## Driving it with drive.sh

The emulator is en-US, so the region starts as Global (Amazon first).

- **Own.** `$D tap '^Piranesi'`, `$D tap 'Show menu'`, `$D tap 'Buy again'`, `$D wait 'Amazon'`. Rows are labelled `<store> | <region>, Open <store>`.
- **Region.** Back to the pile, `$D tap 'Settings'`, `$D swipe 540 1800 540 900 300`, `$D tap 'Store region'`, `$D tap '^Thailand$'`. Reopen the sheet: `Naiin` is now first. It stays first after `adb shell am force-stop com.filloft.gongbook` and a restart.
- **Open.** `$D tap '^Naiin'`. Chrome comes up (`dumpsys activity activities | grep topResumedActivity`). The link is in `adb logcat -d | grep capturedLink` or the `START u0 {act=android.intent.action.VIEW dat=…}` line.
- **Proof.** Nothing is stored in SQLite. The region is in DataStore: `adb exec-out run-as com.filloft.gongbook cat files/datastore/FlutterSharedPreferences.preferences_pb | strings | grep -A1 store_region`.
