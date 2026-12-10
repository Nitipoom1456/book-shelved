# Book Shelved — agent guide
 
Flutter app that shows your unread books ("กองดอง", Thai slang for books you bought but never read) as a real, wobbly **pile** of generated spines. Pull a book onto the **desk** to read it; finish it and it leaves the pile. The pile gets shorter over time — that is the core loop.
 
This is a **portfolio + learning** project. Code quality, motion quality, and tests matter more than feature count.
 
- Linear project: **Book Shelved** (`P-YEY-1`), team `YEY`
- Figma: https://www.figma.com/design/sqrZoZIrV3fOPkLPvdKZnJ
 
## How to work in this repo
 
### Starting a session
Work moves between machines, so the handoff lives in GitHub and Linear, never in local notes. Start every session by reading what is in flight: open PRs (`gh pr list`) and Linear issues in **In Progress**. A ticket stays In Progress until the human merges its PR and moves it to Done.

The user often writes in Thai: reply in Thai. Code, commits, PRs and Linear comments stay in English.

### Picking a ticket
1. Use the Linear MCP: list issues in project `Book Shelved` with label **`Agent-ready`**, status `Todo` or `Backlog`.
2. Pick the highest-priority issue whose **blockers are all Done**. Never start a blocked ticket.
3. Tickets labelled `Design` are the human's by default. Take one when it blocks other work (the owner agreed to this on 2026-12-10), and say so under **Decisions** in the PR.
4. Move the issue to **In Progress** and work on the branch name Linear gives (`gitBranchName`), branched from an up-to-date `main`.
5. Read the whole issue, including the collapsed **Agent notes**. The "Done when" list is the acceptance criteria.
 
### Finishing a ticket
- `dart format .`, `flutter analyze`, and `flutter test` all pass locally.
- Open a PR titled `YEY-<n>: <issue title>`, linking the issue. Describe what changed and how to try it.
- Every PR targets `main`, even when the branch builds on an unmerged PR; tell the human which one to merge first. GitHub retargets a stacked PR only when its base branch is deleted, and stacked PRs here once merged into feature branches instead of `main`.
- The human reviews and merges. The agent never merges.
- Add a short comment on the Linear issue with the PR link. Leave the status for the human to move to Done after review.
- If you had to make a decision the ticket didn't cover, write it in the PR description under **Decisions**.
 
### When something is unclear
Prefer the ticket, then this file, then the repo docs, then the Figma file. If they disagree or none of them answers, stop and comment on the Linear issue with the question instead of guessing on anything hard to undo.
 
## Product rules (don't break these)
 
- **Statuses:** `dong` (unread) · `reading` · `finished` · `dnf`. No wishlist.
- **Allowed transitions:** dong→reading, reading→finished, reading→dnf, reading→dong. Everything else throws.
- **Desk:** at most 3 books with status `reading`.
- **Pile:** only `dong` books, ordered by **dong age**: since `purchasedAt`, or `addedAt` when there is none (`Book.dongSince`). The longest-dong book is at the bottom; on the same date the later-added book is higher. Camera starts at the top.
- **Aging:** pile spines look older the longer they wait (dust, faded cover, yellowed pages; numbers in `docs/design-tokens.md` › Spine). Desk books and the detail page show a clean cover.
- **Piles (later):** user-created, a book belongs to exactly one pile; default pile "Main" can't be deleted. `pileId` exists in the schema from day one.
- **Spine:** color from the cover's dominant color, thickness from page count, **no title on the spine**. The focus line label shows the title.
- **Add book:** Google Books search or ISBN scan → confirm sheet (price THB, purchase date, pile). Manual fallback: only title is required.
- **Language:** TH/EN, EN default. Thai titles must render correctly everywhere.
 
## Architecture
 
```
lib/
  core/
    data/            # repository interfaces + Drift implementation + Google Books client
    design_system/   # tokens (ThemeExtension), AppMotion, GlassSurface, platform/ helpers
    routing/         # go_router config
    l10n/            # ARB files
  features/
    pile/  book_detail/  add_book/  desk/  wrapped/  piles/
```
 
- **State:** `flutter_bloc`. **Cubit by default.** Full `Bloc` only where a ticket asks (book search, for debounce/restartable).
- **DI:** `RepositoryProvider` at the app root. No get_it.
- **Routing:** `go_router`. Routes: `/` pile, `/book/:id` detail, `/add` add-book sheet.
- **Data:** Drift (SQLite), local-first. UI depends only on repository **interfaces** with no Drift types, so a Go backend can replace them later.
- **Platform differences** (scroll physics, back gesture, haptics, transitions, pickers) live only in `core/design_system/platform/`. Feature code never checks `Platform.isIOS`.
- **No comments.** Names, types and tests carry the meaning, so hand-written files have no comments: Dart (doc comments too; `public_member_api_docs` is off), the Makefile and workflow YAML. Generated files are exempt.
 
## Design system rules
 
- Never use raw colors, sizes, durations, or curves in feature code. Use the tokens in `core/design_system` (`AppColors`, `AppTypography`, `AppSpacing`, `AppRadii`, `AppElevation`, `AppSizes`, `AppMotion`).
- Token names mirror the Figma variables: `color/bg/canvas`, `color/text/primary`, `spacing/lg`, `radius/md`, etc. Light and dark values are in the Figma collections `Color · Light` and `Color · Dark`.
- `docs/design-tokens.md` and `docs/motion-spec.md` are the source of truth for values. The Figma MCP is on the Starter plan and runs out of calls fast, so read the docs first and reach for Figma only for what they lack.
- A token you add goes into `docs/design-tokens.md` marked **new**, meaning it still has to be added to Figma. List those under **Decisions** in the PR, along with any screen designed without a Figma frame.
- Fonts: **Fraunces** (display, numbers, book titles) + **Anuphan** (UI text, Thai + Latin).
- Glass = `GlassSurface` widget only. It must support the no-blur fallback via `GlassQuality`.
- Spine colors come from data (book covers), not tokens. That's the one allowed exception.
- Respect reduce-motion: every signature animation has a calm fallback.
 
## Motion
 
Signature moments, in order of importance: spine → detail hero, drag to desk, focus line, pile wobble, new book drops onto the pile. Springs, durations, and curves come from `AppMotion`, which follows `docs/motion-spec.md`. Use fake physics (`SpringSimulation`) — no forge2d outside the spike ticket.
 
## Testing
 
- `bloc_test` for every Cubit/Bloc.
- **Golden tests** for `BookSpine`. They are generated and compared on Linux only (CI runs on ubuntu) and skip on other systems. To regenerate, push the branch, run `make goldens` (the `update-goldens` workflow), then `gh run download <run-id> -n goldens` and commit the images.
- Widget tests that pump `App` pass `AppDependencies().providers` from `test/helpers/app_dependencies.dart`, which stubs every repository.
- Widget tests over a real Drift database leave a timer pending unless every stream subscription is cancelled. Cancel them together (`Future.wait`), then unmount and pump once.
- Widget test for the Add book flow.
- Never hit the real Google Books API in tests. Mock HTTP.
- Repository rules (transitions, desk limit, default pile) have unit tests.
 
## Out of scope
 
Backend/sync, reading session timer, wishlist, store release. Don't add them.
 
