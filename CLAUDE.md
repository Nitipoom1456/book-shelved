# Gong Book — agent guide
 
Flutter app that shows your unread books ("กองดอง", Thai slang for books you bought but never read) as a real, wobbly **pile** of generated spines. Pull a book onto the **desk** to read it; finish it and it leaves the pile. The pile gets shorter over time — that is the core loop.

The app is **Gong Book**, in Thai **กองบุ๊ค**: กอง (gong) is the pile, and the gong is the celebration when you finish a book. It was called Book Shelved until 2026-12-11; the repo keeps that name.
 
This is a **portfolio + learning** project. Code quality, motion quality, and tests matter more than feature count.
 
- Linear project: **Gong Book** (`P-YEY-1`), team `YEY`
- Design System (Claude Design): https://claude.ai/artifact/QtWim6LT7nduyD2V4Xt8G1
- Design canvas (Claude Design): https://claude.ai/artifact/BPpkLEUhhVwZmtzsdHuMNX
- Figma, read-only archive of the early designs: https://www.figma.com/design/sqrZoZIrV3fOPkLPvdKZnJ
 
## How to work in this repo
 
### Starting a session
Work moves between machines, so the handoff lives in GitHub and Linear, never in local notes. Start every session by reading what is in flight: open PRs (`gh pr list`) and Linear issues in **In Progress**. A ticket stays In Progress until the human merges its PR and moves it to Done.

The user often writes in Thai: reply in Thai. Code, commits, PRs and Linear comments stay in English.

### Moving between machines
The owner switches between a Mac and a Windows PC, often mid-ticket. Push before switching; the other machine picks up from the branch and the PR.
- Fresh checkout: `make setup` (also generates l10n). Copy `config/dev.example.json` to `config/dev.json` and add the Google Books key; it is gitignored, so every machine needs its own.
- `make check` runs the same checks as CI on both systems. `.gitattributes` keeps text files LF.
- iOS builds need the Mac (Xcode). The Android emulator works on both (`make emulator`, `make apk`).
- Windows: run shell commands in Git Bash, and put Flutter's `bin` on its `PATH` if `flutter` is missing. There is no Python, so script with perl, sed or Dart. Pass commit messages through a heredoc (`git commit -F -`); PowerShell here-strings break them.

### Picking a ticket
1. Use the Linear MCP: list issues in project `Gong Book` with label **`Agent-ready`**, status `Todo` or `Backlog`.
2. Pick the highest-priority issue whose **blockers are all Done**. Never start a blocked ticket.
3. Tickets labelled `Design` are the human's by default. Take one when it blocks other work (the owner agreed to this on 2026-12-10), and say so under **Decisions** in the PR.
4. Move the issue to **In Progress** and work on the branch name Linear gives (`gitBranchName`), branched from an up-to-date `main`. Set the status by its ID from `list_issue_statuses`: Linear ignores a status name without an error.
5. Read the whole issue, including the collapsed **Agent notes**. The "Done when" list is the acceptance criteria.
 
### Finishing a ticket
- `dart format .`, `flutter analyze`, and `flutter test` all pass locally.
- Open a PR titled `YEY-<n>: <issue title>`, linking the issue. Describe what changed and how to try it.
- Every PR targets `main`, even when the branch builds on an unmerged PR; tell the human which one to merge first. GitHub retargets a stacked PR only when its base branch is deleted, and stacked PRs here once merged into feature branches instead of `main`.
- The human reviews and merges. The agent never merges.
- Add a short comment on the Linear issue with the PR link. Leave the status for the human to move to Done after review.
- If you had to make a decision the ticket didn't cover, write it in the PR description under **Decisions**.
 
### When something is unclear
Prefer the ticket, then this file, then the repo docs, then the Design System and Design canvas. If they disagree or none of them answers, stop and comment on the Linear issue with the question instead of guessing on anything hard to undo.
 
## Product rules (don't break these)
 
- **Statuses:** `wish` (not bought yet, กองทิพย์) · `dong` (unread) · `reading` · `finished` · `dnf`.
- **Allowed transitions:** wish→dong ("Bought it", `markBought`), dong→reading, reading→finished, reading→dnf, reading→dong, dnf→dong (back to its pile) dnf→reading ("Keep reading", under the desk limit) and finished→dong ("Read again", `readAgain` only: the same book goes back to the default dong pile and the finished read is kept in `Book.pastReads`). Everything else throws. A `wish` book never goes to the desk. A wish can also be deleted (`deleteWish`), and a book that was only just added and never started can be taken back (`undoAdd`, Explore's undo).
- **Desk:** at most 3 books with status `reading`.
- **Piles:** kind `dong` or `wish`, same UI and gestures for both. A dong pile stacks `dong` books, a wish pile stacks `wish` books. A book belongs to exactly one pile; each kind has a default pile that can't be deleted ("Main", "Wishlist").
- **Pile order:** `default` mode = **dong age**: since `purchasedAt`, or `addedAt` when there is none; a re-read counts from the day it came back (`Book.dongSince`). The longest-dong book is at the bottom; on the same date the later-added book is higher, and a new book falls into its own slot. `custom` mode (after Shuffle / Re-arrange) = per-book `sortOrder`, and a new book lands on top. After Smash the pile is **scattered**; the positions are saved on the device (never synced, `AppDatabase.localOnlyTables`, which also holds Explore's saved cards, the daily pile heights and the sync cursors) until Default / Shuffle / Re-arrange. Camera starts at the top.
- **Aging:** pile spines look older the longer they wait (dust, faded cover, yellowed pages; numbers in `docs/design-tokens.md` › Spine). Desk books and the detail page show a clean cover.
- **Press timeline on a spine:** tap = open detail; hold ~150 ms = jiggle; hold ~450 ms = lift to drag.
- **Free vs paid:** never hardcode limits. Ask `EntitlementService` (YEY-32). Free = local only, 1 dong + 1 wish pile, 50 / 30 books per pile, preset themes, seasonal themes in season. Paid = one-time **lifetime** purchase. Never block adding a book: over the cap it rolls onto the floor.
- **Spine:** drawn at its real size, one scale for the whole pile (`BookSize` in millimetres → `SpineMetrics`): Google Books `dimensions`, else a size chip (pocket / A5 / B5 / large), else a guess from the page count. A chip beats the measured height and width but keeps a measured thickness. The "cm tall" number adds up the same thicknesses. Color from the cover's dominant color, **no title on a drawn spine**; the focus line label shows the title. A **spine photo** (YEY-88, `/spine`) replaces the drawing in the pile, on the shelf and in Smash, with aging still drawn over it; the desk shows covers (the owner's choice, 2026-12-22). `Book.spinePhoto` is a file name, never a path (iOS moves the app's folder), and photos no book uses are cleared at launch.
- **Add book:** Google Books search or ISBN scan → confirm sheet (price THB, purchase date, pile). Manual fallback: only title is required. Every path first asks `findDuplicate` (same ISBN, or same title and author when either side has no ISBN) and shows `showDuplicateSheet` instead of adding: read again, go to it, bought it, or add another copy (YEY-86). ISBNs are stored as ISBN-13. A Thai book with no cover borrows one from another Thai edition with the same title and volume (`borrowCover`, YEY-94): only the cover, after the confirm sheet is open, labelled and removable. With no cover at all, the confirm sheet offers a photo like the manual form (`CoverPicker`); cover photos no book uses are cleared at launch, matched by file name. The database keeps a cover photo's file name and `DriftBookRepository` builds `Book.coverPath` from the app's current folder, because iOS moves that folder (YEY-95). Search puts Thai results first when `Bookstores.readsThai` (app in Thai or Thai bookstores), the same rule as Explore.
- **Explore** (YEY-87): cards of suggested books at `/explore`, opened from a wish pile. Right = that wish pile, left = skip, up = the default dong pile, tap = details, one undo. Right and up run the duplicate check first (`resolveDuplicate`, shared with Add book); cancelling costs no swipe. Free gives 12 swipes a day (`EntitlementService.swipesPerDay`), counted from the `explore_swipes` rows since local midnight, so an undo gives one back. `ExploreRecommender` (pure) ranks: authors and categories of the library weighted by stars, picked genres, only editions in a language the app speaks (Thai, weighted up, and English when the app is in Thai or the bookstore region is Thailand; English alone otherwise), `assets/explore/thai_favourites.json` as filler. Google ignores the language filter, so a Thai genre search pairs a Thai word with Google's English category (`ExploreGenre.thaiWord`, `thaiShelf`); Google has no category for fantasy, mystery or sci-fi, so a Thai book gets one of those only when its title or description says so (`thaiSigns`). A skipped book returns only after 90 days and only when a book by the same author was finished since and rated 4 or 5. Reasons on a card must be true: never claim what other readers like.
- **Times read** = every finish of a book, `Book.finishes`. Statistics count finishes, never `status == finished`.
- **Finishing a book rings the gong** (YEY-72): sound, haptic and a celebration. It is the app's signature reward. Then a skippable sheet takes stars and a note, and the book flies up to the **finished shelf** (YEY-85).
- **Finished shelf:** the last page of the pile swipe. One wooden row per year finished, newest on top; DNF books lie at the end of their year's row. No free-tier limit.
- **Notifications are local** (YEY-68): scheduled on the device, asked for at first launch, with per-type settings, caps and quiet hours. Server push is paid and comes later (YEY-74).
- **Accounts** (YEY-40): Sign in with Apple and Google, no passwords. Only paid features need one, so the paywall is the only place that offers sign-in, and Settings shows Account only while signed in (and a row to the paywall while free). An account holds at most one Apple and one Google sign-in (`Account.providers`): Settings › Account offers the missing one (`AuthRepository.link`). A sign-in that already has an account is refused, never merged (the owner's choice, 2026-12-23); the dialog says to keep the account with Lifetime, never "with your books": an empty account shows the books on the phone too, so the one to delete may be the one that is open. Deleting the account erases it on the server and never touches the local library. Only a 401 from `/v1/auth/refresh` signs a person out: a rate limit, a server error or no connection keeps the session. The refresh token is in secure storage, the access token only in memory. Without `API_BASE_URL` the app has no accounts at all (README › Accounts).
- **Buying Lifetime** (YEY-44): one non-consumable per store through RevenueCat, always tied to an account (RevenueCat's app user id is our user id), so buying and restoring sign in first. `RevenueCatEntitlementService` runs when the system has a key and accounts are set up; otherwise, or with `DEV_ENTITLEMENT` in a debug build, it is `LocalEntitlementService`. The device remembers which account owns Lifetime, so a paid app starts paid and offline. Only an answer from the store takes Lifetime away, never an error. `buy` asks whether the account has it before charging. Someone signed out never reaches RevenueCat until they open the paywall. After a purchase the server may still say 403 `entitlements/required`: sync then asks it to check the store (`/v1/me/entitlements/refresh`) and tries again. The paywall shows the store's own price text and lists only what the app can do today: a card that adds a paid feature adds its line.
- **Sync** (YEY-41): Lifetime and signed in only (`EntitlementService.canSync`). The device's database stays the app's only source; `ApiSyncService` runs beside it. Per row, the later `updatedAt` wins. Every write to `books` or `piles` goes through `LocalEdits.edit` (or `derive` for values the app works out itself, such as the spine color, which must never beat a real edit); a write that skips them is never sent. Deleting is `deletedAt`, never a `DELETE`, and every read filters it (`PileQueries`). A book whose pile is missing or deleted lies in the default pile of its kind. Photos sync after the rows (`PhotoSync`, YEY-43): a cover or spine photo is a file name on one device and a key in storage (`coverPhotoKey`, `spinePhotoKey`). A file without a key is waiting to be uploaded, a key without a file to be downloaded. An upload is shrunk first (`PhotoShrinker`: 800 px, JPEG, about 120 KB) and goes to a signed link without the bearer token. A new spine photo clears the key, a key belongs to one account, and covers from Google Books are never uploaded. A server without storage (503) still syncs everything else. Deleted rows leave the server after 180 days (YEY-76). A pull from before that answers 410 `sync/cursor-expired`: the table is then pulled again from the start (`full=true`), and rows this device had sent but did not get back are marked deleted. Unsent edits, books put aside and the default piles stay. Two phones can put more than 3 books on the desk; the desk then grows a row and takes no more. Sync runs at start, on resume, 3 s after an edit, on pulling the pile down and from Settings › Account, the only place that shows its status. A row the server refuses is kept, skipped and reported as a failure.
- **First sign-in** (YEY-42): the first sync with an account uploads the whole library behind a progress sheet (`MoveInGate`, `MoveInSheet`), which waits until the pile page is on top. When the device has books and the account has books too, nothing is sent or fetched until the person answers (`SyncStatus.waiting`): **Merge** uploads as usual; **Keep account only** puts this device's books and piles aside (`aside`, never synced), out of every read (`PileQueries.isLiveBook`, `isLivePile`) but never deleted. Settings brings them back, signed in or not, and a book also returns when its own account sends it. The default piles have the same id everywhere, so they are never put aside: the account's version wins.
- **My theme** (YEY-45): one theme per device that the person makes, a mix of any background and any palette, or a photo. Paid (`canUseCustomTheme`); a free user can try everything in the editor and meets the paywall on saving. The root `ThemeCubit` remembers what they wanted (`saveCustom`) and saves it when Lifetime arrives, because the paywall closes the editor; leaving the paywall forgets it. Losing Lifetime shows Paper and keeps the theme. It is never synced: the theme is JSON in the preferences and the photo a file in the app's `themes` folder, shrunk and blurred, never the original. Every made background goes through `ReadableBackground`, which strengthens a veil until text passes 4.5:1. Snow is its own painter: `ChristmasBackground` also turns on the decorations.
- **Spine finishes** (YEY-46): cloth, leather, gold foil and hardcover, drawn by `SpineFinishPainter` over the cover and under the dust, never from an image. `Book.spineFinish` wins over `Pile.spineFinish`; null on a book means "same as its pile", and `plain` is a real choice. `SpineFinishScope.of` is the only place that decides what shows: a wish, a book with a spine photo and a phone without Lifetime show plain, but the choice is kept and synced. Everyone can try a finish; saving is paid (`canUsePremiumSpines`), and the root `SpineFinishCubit` remembers what they wanted and saves it when Lifetime arrives. A finish never changes the book's size.
- **Reading goal** (YEY-47): one goal at a time, "down to N books or cm by a date", counted over every unread book in all dong piles together (`BookRepository.watchUnread`), because the synced `Goal` names no pile. Paid (`canSetReadingGoals`); anyone can fill in the form at `/goal` and meets the paywall on saving, and the root `ReadingGoalCubit` remembers it until Lifetime arrives. The ring beside a dong pile's height is the only entry. Two devices can each make a goal: the newest counts, and setting or removing one deletes them all. Changing a goal keeps its row and so its start. The start is worked out from the status events at `createdAt` (`watchUnread(at:)`), never read from a snapshot: snapshots stay on one device and a day's row changes until midnight. `PileRecorder` writes one snapshot a local day (`pile_snapshots`, books and cm) for everyone, free or paid, so the chart has a past when a goal is set. Copy is kind: no scolding when the pile grows or the date passes, no days counted down, and no notification.
- **Home screen widgets** (YEY-48): small = the book that has waited longest in any dong pile, on its cover color; medium = the default dong pile (picture, count, height). Paid (`canUseHomeWidget`): a free phone shows "Unlock with Lifetime", opens the paywall, and is sent no books. The app sends one card of finished texts (`PileCard`) and one PNG (`PilePicture`, drawn with the pile's own spine painter; never redraw spines natively); `PileWidgetPublisher` sends them when the books, piles, Lifetime, language or day change. Only the day number is worked out natively (`since` plus texts with `#`), so it is right at midnight without opening the app. Android is `RemoteViews` (`PileCardWidget`), iOS is WidgetKit (`ios/PileWidget`), which reads the app group `group.com.filloft.gongbook`. A field added to the card must be optional on both sides: after an update the widget reads the old card until the app is opened. Taps are links `gongbook://widget/…`, handled by `NotificationGate`; Flutter's own deep linking is off, or every tap would open twice.
- **Buy online** (YEY-35, YEY-49): store links on a wish, and behind the overflow menu on every other book. The stores come from the server (`GET /v1/config/stores`, no account, no token), asked for at launch and on resume. That list replaces the built-in one and is kept on the device; `defaultBookStores` is only for an app that has never had an answer or has no `API_BASE_URL`. An empty list is an answer: the section and the menu disappear. Affiliate ids live only in the server's database, never in this repo. The disclosure always shows next to the links, and Amazon's own sentence, in English in every language, whenever its link carries a `tag`.
- **Language:** TH/EN, EN default. Thai titles must render correctly everywhere.
 
## Architecture
 
```
lib/
  core/
    api/             # ApiProblem, ApiClient + models generated from the server's contract
    auth/            # AuthRepository: accounts, sessions, tokens
    home_widget/     # HomeWidgets: sends the card to the home screen, reports taps
    sync/            # SyncService: pushes and pulls the Drift tables, row by row
    data/            # repository interfaces + Drift implementation + Google Books client
    design_system/   # tokens (ThemeExtension), AppMotion, GlassSurface, platform/ helpers
    routing/         # go_router config
    l10n/            # ARB files
  features/
    pile/  piles/  theme_editor/  shelf/  desk/  book_detail/  add_book/  wrapped/  notifications/  settings/  splash/  explore/  spine_photo/  spine_finish/  reading_goal/  home_widget/  account/
```
 
- **State:** `flutter_bloc`. **Cubit by default.** Full `Bloc` only where a ticket asks (book search, for debounce/restartable).
- **DI:** `RepositoryProvider` at the app root. No get_it.
- **Routing:** `go_router`. Routes: `/` pile, `/book/:id` detail, `/add` add-book sheet, `/explore` book cards to swipe, `/spine` spine camera (pops the photo's name), `/piles` pile manager, `/theme` theme editor (from the theme picker in Settings), `/settings`, `/goal` reading goal sheet (from the ring in the pile header), `/month/:month` monthly summary sheet (`yyyy-mm`, opened from its notification), `/wrapped` Wrapped archive (from Settings), `/wrapped/:year` a year's Wrapped story (the December pill in the pile header), `/paywall` Lifetime paywall (from every free limit and from Settings), `/sign-in` sign-in sheet (pops `true`; only the paywall opens it).
- **Data:** Drift (SQLite), local-first. UI depends only on repository **interfaces** with no Drift types, so a Go backend can replace them later.
- **API:** the contract is `openapi.yaml` in the public repo `gong-book-api`, pinned by tag in `api_spec_version`. After changing the tag run `make api-models`; never edit `lib/core/api/generated/`. Those types stay inside the data layer: repository interfaces map them to domain models. `ApiClient` is written by hand over dio, and a failed call throws `ApiProblem` (`unreachable` when the server never answered).
- **Platform differences** (scroll physics, back gesture, haptics, transitions, pickers) live only in `core/design_system/platform/`. Feature code never checks `Platform.isIOS`.
- **No comments.** Names, types and tests carry the meaning, so hand-written files have no comments: Dart (doc comments too; `public_member_api_docs` is off), the Makefile and workflow YAML. Generated files are exempt.
 
## Design system rules
 
- **UI work (screens, widgets, motion, theming) loads the `taste` skill before writing code.** The skill is installed in the owner's local Claude Code, not in claude.ai. When it doesn't fit (the installed `taste-skill` builds websites), load `ui-ux-pro-max:design` instead (the owner's choice, 2026-12-15). If neither is there, say so in the PR and carry on with this file's rules.
- Never use raw colors, sizes, durations, or curves in feature code. Use the tokens in `core/design_system` (`AppColors`, `AppTypography`, `AppSpacing`, `AppRadii`, `AppElevation`, `AppSizes`, `AppMotion`).
- Token names are the same in the Design System, the docs and code: `color/bg/canvas`, `color/text/primary`, `spacing/lg`, `radius/md`, etc.
- Code reads `docs/design-tokens.md` and `docs/motion-spec.md`: they are the source of truth for values. The Design System is where people look at and edit the design; a change there reaches the code through a sync ticket. Figma is a read-only archive, so don't design or look up values there.
- A token you add goes into `docs/design-tokens.md` and under **Decisions** in the PR, so it can be synced into the Design System. Also list there any screen designed without a frame on the Design canvas.
- `color/brand/ci` and `color/brand/on-ci` are for the logo, the splash and brand graphics only (about 3:1), never for small text.
- Fonts: **Fraunces** (display, numbers, book titles) + **Anuphan** (UI text, Thai + Latin).
- Glass = `GlassSurface` widget only. It must support the no-blur fallback via `GlassQuality`.
- Spine colors come from data (book covers), not tokens. The other exception is the Apple and Google sign-in buttons, whose colors and logos follow each company's brand rules.
- Respect reduce-motion: every signature animation has a calm fallback.
 
## Motion
 
Signature moments, in order of importance: spine → detail hero, drag to desk, focus line, pile wobble, new book drops onto the pile. Springs, durations, and curves come from `AppMotion`, which follows `docs/motion-spec.md`. Use fake physics (`SpringSimulation`) everywhere except **Smash** (YEY-7), which uses forge2d for the scattered books (YEY-80: 30 fully simulated, the rest floor-only). Keep forge2d on 0.14: it is pure Dart, while 0.15 and later bind native Box2D and need a C toolchain. Animated theme backgrounds (YEY-34) pause with reduce motion, in the background, when `GlassQuality` is downgraded, and while another page covers the pile; `ThemeBackdrop` owns those rules. Read the date through an injected `now` wherever a season matters (Christmas is free in December), so tests pass in every month. Any change that rearranges the pile (Default, Shuffle, gathering from the floor) flies the books through `PileFlight`, which matches them by book id; route new arrangements through it too.

### Gestures on the pile screen

Which gesture wins where (YEY-83). The motion behind each one is in `docs/motion-spec.md`, moments 1, 4, 13 and 18.

- **One-finger horizontal drag, anywhere on the screen:** switch pile. The page and the pile's lean follow the finger. A release past 35 % of the width, or a fling, turns the page; anything less springs back.
- **Two fingers:** one recognizer decides once they move: a change in their distance zooms (YEY-81), a sideways shift of their midpoint turns the pile (YEY-82). A second finger that lands before a one-finger gesture has started beats it. A two-finger vertical drag does nothing.
- **Tilting the phone:** turns the pile a little (YEY-82), off under reduce motion or in Settings › Motion. The sensor runs only while a normal pile is on screen, in portrait, with the app in front.
- **Shaking the phone:** a light shake wobbles the pile, a hard shake smashes it (YEY-30, motion-spec moment 21). Settings › Motion › Shake to smash turns off only the smash. Nothing under reduce motion. The sensor runs only while a normal pile is on screen with the app in front, in either orientation.
- **Long-press (450 ms) before moving:** lift a book to the desk. Moving first makes it a swipe.
- **Vertical drag:** scroll the pile. Whichever axis passes the touch slop first wins. Pulling down past the top syncs (`PullToSync`, a `RefreshIndicator`), only while sync is on.
- **Explore cards** (their own page, motion-spec moment 24): one finger drags the card in any direction; right, left and up mean something, down does not.
- **Exceptions:** a smashed pile keeps one-finger drags inside the scatter for nudging and panning. A shelf row wider than the screen keeps its sideways drag to scroll the row. While a pile is being re-arranged the swipe is paused across the whole screen. The left and right system gesture insets belong to the system back gesture.

One recognizer, at the screen level, drives the swipe (`PileSwipe`). Anything that needs the sideways drag follows it (`PileSwipeFollower`), keeps its own area (`PileSwipe.keep`) or pauses it (`PileSwipe.pause`); never add a second horizontal drag recognizer to the pile screen, because the deeper one would win the arena.
 
## Testing
 
- `bloc_test` for every Cubit/Bloc.
- **Golden tests** for `BookSpine`. They are generated and compared on Linux only (CI runs on ubuntu) and skip on other systems. To regenerate, push the branch, run `make goldens` (the `update-goldens` workflow), then `gh run download <run-id> -n goldens` and commit the images.
- Widget tests that pump `App` pass `AppDependencies().providers` from `test/helpers/app_dependencies.dart`, which stubs every repository. Its `FakeCoverCache` stands in for `CoverCache`: every online cover goes through `CoverCache`, never a bare `NetworkImage`.
- Widget tests over a real Drift database leave a timer pending unless every stream subscription is cancelled. Cancel them together (`Future.wait`), then unmount and pump once.
- A fresh ticker reads 0 ms on its first frame, so one long `pump(duration)` never moves it: pump many short frames instead. The re-arrange jiggle repeats forever, so `pumpAndSettle` times out while re-arranging. Pile widget tests share `test/features/pile/pile_test_kit.dart`.
- `rootBundle` keeps a future from an earlier test's zone, so a widget test that loads an asset calls `rootBundle.clear()` in `setUp`, or it hangs from the second test on.
- The l10n output (`lib/core/l10n/gen/`) is generated, not committed: run `flutter gen-l10n` after editing ARB files before `flutter analyze`.
- Profile traces of the main flows: `make perf` (`integration_test/perf_test.dart`), method and numbers in `docs/perf.md`. Glass quality is forced with `--dart-define=GLASS_QUALITY=blur|solid`.
- Widget test for the Add book flow.
- Never hit the real Google Books API in tests. Mock HTTP.
- Repository rules (transitions, desk limit, default pile) have unit tests.
 
## Out of scope
 
Until their milestone starts: store release (M6), trends from social media (parked, YEY-52). Reading session timer and import/export are out entirely. Don't add them early.
 
