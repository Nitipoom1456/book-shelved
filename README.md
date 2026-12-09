# Book Shelved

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
