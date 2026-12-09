# Book Shelved

[![CI](https://github.com/Nitipoom1456/book-shelved/actions/workflows/ci.yaml/badge.svg?branch=main)](https://github.com/Nitipoom1456/book-shelved/actions/workflows/ci.yaml)

Your unread books ("กองดอง") as a real, wobbly pile of generated spines. Pull a book onto the desk to read it; finish it and it leaves the pile.

## Requirements

- Flutter **3.50.2** (stable), pinned in [`.fvmrc`](.fvmrc). With [FVM](https://fvm.app): `fvm use`.
- Android SDK and an emulator, or Xcode and an iOS simulator.

## Run

```sh
flutter pub get
flutter run
```

`flutter pub get` also generates the localizations from `lib/core/l10n/arb/` into `lib/core/l10n/gen/` (git-ignored).

Book search uses the Google Books API. It works without a key, but the shared unauthenticated quota runs out often. To use your own key:

```sh
flutter run --dart-define=GOOGLE_BOOKS_API_KEY=<your key>
```

## Check

```sh
dart format .
flutter analyze
flutter test
```

## Structure

```
lib/
  main.dart          -> bootstrap()
  bootstrap.dart     builds dependencies, runs App
  app.dart           RepositoryProvider root, MaterialApp.router, l10n
  core/
    data/  design_system/  l10n/  routing/
  features/
    pile/  book_detail/  add_book/  desk/  wrapped/  piles/
```

Routes: `/` pile, `/book/:id` book detail, `/add` add book (bottom sheet over the pile).

Languages: English (default and fallback) and Thai.

## CI

Every pull request and every push to `main` runs [CI](.github/workflows/ci.yaml) on ubuntu with the Flutter version from `.fvmrc`: `flutter pub get`, `dart format --set-exit-if-changed .`, `flutter analyze`, `flutter test`. When tests fail, the golden diff images are uploaded as the `golden-failures` artifact of the run.

## Golden tests

Golden images render differently per OS, so baselines are generated on ubuntu only, the same OS CI uses. Don't commit goldens generated on Windows or macOS.

To regenerate them:

1. Push your branch.
2. Run the **Update goldens** workflow on it: `gh workflow run update-goldens.yaml --ref <your-branch>` (or Actions → Update goldens → Run workflow).
3. Download the `goldens` artifact: `gh run download -n goldens`, then commit the images.

Locally on Linux you can run `flutter test --update-goldens` directly.
