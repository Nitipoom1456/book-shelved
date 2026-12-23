# Gong Book (กองบุ๊ค)

[![CI](https://github.com/Nitipoom1456/book-shelved/actions/workflows/ci.yaml/badge.svg?branch=main)](https://github.com/Nitipoom1456/book-shelved/actions/workflows/ci.yaml)

Your unread books ("กองดอง") as a real, wobbly pile of generated spines. Pull a book onto the desk to read it; finish it and it leaves the pile.

The name: กอง (gong) is the pile, and the gong is the celebration when you finish a book. The app was called Book Shelved until December 2026, which is why the repo and the Dart package are still named `book-shelved` / `book_shelved`.

## Requirements

- Flutter **3.50.2** (stable), pinned in [`.fvmrc`](.fvmrc). With [FVM](https://fvm.app): `fvm use`.
- Android SDK and an emulator, or Xcode and an iOS simulator.

## Run

```sh
flutter pub get
flutter run
```

`flutter pub get` also generates the localizations from `lib/core/l10n/arb/` into `lib/core/l10n/gen/` (git-ignored).

Book search uses the Google Books API. It works without a key, but the shared unauthenticated quota runs out often. To use your own key, copy the example config and put the key in it:

```sh
cp config/dev.example.json config/dev.json
flutter run --dart-define-from-file=config/dev.json
```

`config/dev.json` is git-ignored, so the key never gets committed. `make run`, `make run-demo` and `make apk` pass the file automatically when it exists. In Google Cloud, restrict the key to the Books API, and add the Android package and iOS bundle id restrictions before you ship a build.

The design system gallery shows every token and the glass surface in light and dark. It has no link in the app; open it with:

```sh
flutter run --route=/dev/gallery
```

Token values come from `docs/design-tokens.md` and `docs/motion-spec.md`, which mirror the [Gong Book Design System](https://claude.ai/artifact/QtWim6LT7nduyD2V4Xt8G1) in Claude Design. Fonts are Fraunces and Anuphan, both under the SIL Open Font License (`assets/fonts/`).

## Accounts

Sign-in is off until it is set up: without `API_BASE_URL` the app shows no trace of accounts. Each value goes in `config/dev.json`:

| Value | From |
| --- | --- |
| `API_BASE_URL` | the [gong-book-api](https://github.com/Nitipoom1456/gong-book-api) server. Locally `http://10.0.2.2:8080` on the Android emulator, `http://localhost:8080` on the iOS simulator. A release build accepts only `https` |
| `APPLE_SERVICE_ID` | the Services ID from the Apple developer account. Turns on Sign in with Apple on both systems |
| `GOOGLE_SERVER_CLIENT_ID` | the **web** OAuth client ID from Google Cloud |
| `GOOGLE_IOS_CLIENT_ID` | the iOS OAuth client ID. Google sign-in needs both |

The server needs matching settings (its README › Set up sign-in). In Google Cloud, also create an Android client with the package name `com.filloft.gongbook` and the SHA-1 of the signing key. When that is wrong, Android reports it as "cancelled", so the sheet stays silent.

iOS needs one more file:

```sh
cp ios/Flutter/Accounts.example.xcconfig ios/Flutter/Accounts.xcconfig
```

Put the reversed iOS client ID in it. **Without the right one, tapping Sign in with Google closes the app.** The file also turns on the Sign in with Apple capability, which needs a paid Apple Developer team: with a free personal team, device builds stop signing. That is why it is opt-in and git-ignored. Without the file the app signs with `RunnerFree.entitlements`, which holds only the App Group of the home screen widgets.

Someone signed in with Apple or Google can add the other one in Settings › Account, and then either one opens the same account. If the other one already has an account of its own, the server refuses and the app says which account to keep.

## Purchases

Lifetime is sold through RevenueCat, and only to a signed-in account. Without a key for the system the app runs on, or without accounts, nothing is for sale and the paywall says "Coming soon". Each value goes in `config/dev.json`:

| Value | From |
| --- | --- |
| `REVENUECAT_IOS_KEY`, `REVENUECAT_ANDROID_KEY` | RevenueCat › API keys, the **public** SDK key of each store. Never the secret one: that belongs to the server |
| `TERMS_URL`, `PRIVACY_URL` | the pages the paywall links to. A link without an address is hidden |

In RevenueCat, the current offering needs a package of the type **Lifetime** whose product unlocks the entitlement `lifetime`. The price comes from the store. The rest of the setup is in the server's README › Purchases. For iOS, also turn on the In-App Purchase capability in Xcode.

To work on paid features without buying, set `"DEV_ENTITLEMENT": "lifetime"` or `"free"`: a debug build then ignores the store and shows the Lifetime switch in Settings. RevenueCat's Test Store key works in debug builds only, and closes a release build on purpose.

## Sync

With Lifetime and an account, the library syncs between phones. To try it locally, run the server (`task up`, `task dev` in gong-book-api), set `API_BASE_URL` and `"DEV_ENTITLEMENT": "lifetime"` in `config/dev.json`, sign in, and give the account Lifetime on the server too (its README › Switch a test account between free and paid). Settings › Account shows the status, and pulling the pile down syncs at once.

Photos of covers and spines go to object storage through links the server signs. The server's local storage signs links to `localhost:9000`, so an Android emulator needs `adb reverse tcp:9000 tcp:9000` to reach it.

The first sign-in uploads the library with a progress sheet. To see the merge question, sign in to the same account from a second emulator, or after `make reset-app`, with books on that device.

## Home screen widgets

Two widgets, small and medium, for people with Lifetime. Add them from the phone's widget picker, then open the app once so it can fill them.

On iOS the app and the widget share an App Group, `group.com.filloft.gongbook`. In Xcode, choose your team for both targets, **Runner** and **PileWidget**; automatic signing registers the group, and a free personal team is enough.

## Buy online

The store links work without a server: the app has a list of its own. With `API_BASE_URL` set, it asks the server for the list at launch and whenever it comes back to the front, and keeps the last one for when it is offline. Turning a store off or adding an affiliate id happens in the server's database (its README › Bookstores), so it needs no release. An open page may show the old list until it is opened again.

## Check

```sh
dart format .
flutter analyze
flutter test
```

## Make

The [Makefile](Makefile) wraps the common commands. Run `make` to list every target.

| Command | What it does |
|---|---|
| `make check` | format-check, api-models-check, analyze and test, same as CI (needs the network) |
| `make emulator` | start the `medium_phone` Android emulator |
| `make run` | debug build, demo data on first launch |
| `make run-demo DEVICE=emulator-5554` | release build with demo data |
| `make reset-app` | wipe app data to see the first launch again |
| `make gen` | regenerate Drift code after changing tables |
| `make api-models` | download the API contract and regenerate its Dart models |

Override the tools when they are not on `PATH`, for example `make test FLUTTER=C:/flutter/bin/flutter.bat` or `make reset-app ADB=%LOCALAPPDATA%/Android/Sdk/platform-tools/adb.exe`. On Windows, `make` comes from `winget install ezwinports.make`.

## API contract

The app talks to [gong-book-api](https://github.com/Nitipoom1456/gong-book-api) through its `openapi.yaml`, published with every release of that repo. [api_spec_version](api_spec_version) names the release this app is built against, and the Dart models in `lib/core/api/generated/` come from it. Never edit them by hand.

To move to a newer contract:

1. Write the new tag, such as `v0.3.0`, in `api_spec_version`.
2. Run `make api-models`.
3. Commit both. CI downloads the same release and fails when the models differ.

## Structure

```
lib/
  main.dart          -> bootstrap()
  bootstrap.dart     builds dependencies, runs App
  app.dart           RepositoryProvider root, MaterialApp.router, l10n
  core/
    api/  data/  design_system/  l10n/  routing/
  features/
    pile/  book_detail/  add_book/  desk/  wrapped/  piles/
```

Routes: `/` pile, `/book/:id` book detail, `/add` add book (bottom sheet over the pile).

Languages: English (default and fallback) and Thai.

## CI

Every pull request and every push to `main` runs [CI](.github/workflows/ci.yaml) on ubuntu with the Flutter version from `.fvmrc`: `flutter pub get`, `dart format --set-exit-if-changed .`, `make api-models-check`, `flutter analyze`, `flutter test`. When tests fail, the golden diff images are uploaded as the `golden-failures` artifact of the run.

## Golden tests

Golden images render differently per OS, so baselines are generated on ubuntu only, the same OS CI uses. Don't commit goldens generated on Windows or macOS.

To regenerate them:

1. Push your branch.
2. Run the **Update goldens** workflow on it: `gh workflow run update-goldens.yaml --ref <your-branch>` (or Actions → Update goldens → Run workflow).
3. Download the `goldens` artifact: `gh run download -n goldens`, then commit the images.

Locally on Linux you can run `flutter test --update-goldens` directly.
