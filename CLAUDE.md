# Book Shelved — agent guide
 
Flutter app that shows your unread books ("กองดอง", Thai slang for books you bought but never read) as a real, wobbly **pile** of generated spines. Pull a book onto the **desk** to read it; finish it and it leaves the pile. The pile gets shorter over time — that is the core loop.
 
This is a **portfolio + learning** project. Code quality, motion quality, and tests matter more than feature count.
 
- Linear project: **Book Shelved** (`P-YEY-1`), team `YEY`
- Figma: https://www.figma.com/design/sqrZoZIrV3fOPkLPvdKZnJ
 
## How to work in this repo
 
### Picking a ticket
1. Use the Linear MCP: list issues in project `Book Shelved` with label **`Agent-ready`**, status `Todo` or `Backlog`.
2. Pick the highest-priority issue whose **blockers are all Done**. Never start a blocked ticket.
3. Never pick tickets labelled `Design` — those are done by the human in Figma.
4. Move the issue to **In Progress** and work on the branch name Linear gives (`gitBranchName`).
5. Read the whole issue, including the collapsed **Agent notes**. The "Done when" list is the acceptance criteria.
 
### Finishing a ticket
- `dart format .`, `flutter analyze`, and `flutter test` all pass locally.
- Open a PR titled `YEY-<n>: <issue title>`, linking the issue. Describe what changed and how to try it.
- Add a short comment on the Linear issue with the PR link. Leave the status for the human to move to Done after review.
- If you had to make a decision the ticket didn't cover, write it in the PR description under **Decisions**.
 
### When something is unclear
Prefer the ticket, then this file, then the Figma file. If they disagree or none of them answers, stop and comment on the Linear issue with the question instead of guessing on anything hard to undo.
 
## Product rules (don't break these)
 
- **Statuses:** `dong` (unread) · `reading` · `finished` · `dnf`. No wishlist.
- **Allowed transitions:** dong→reading, reading→finished, reading→dnf, reading→dong. Everything else throws.
- **Desk:** at most 3 books with status `reading`.
- **Pile:** only `dong` books. Newest on top. Camera starts at the top.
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
 
## Design system rules
 
- Never use raw colors, sizes, durations, or curves in feature code. Use the tokens in `core/design_system` (`AppColors`, `AppTypography`, `AppSpacing`, `AppRadii`, `AppMotion`).
- Token names mirror the Figma variables: `color/bg/canvas`, `color/text/primary`, `spacing/lg`, `radius/md`, etc. Light and dark values are in the Figma collections `Color · Light` and `Color · Dark`.
- Fonts: **Fraunces** (display, numbers, book titles) + **Anuphan** (UI text, Thai + Latin).
- Glass = `GlassSurface` widget only. It must support the no-blur fallback via `GlassQuality`.
- Spine colors come from data (book covers), not tokens. That's the one allowed exception.
- Respect reduce-motion: every signature animation has a calm fallback.
 
## Motion
 
Signature moments, in order of importance: spine → detail hero, drag to desk, focus line, pile wobble, new book drops onto the pile. Springs, durations, and curves come from `AppMotion`, which follows `docs/motion-spec.md`. Use fake physics (`SpringSimulation`) — no forge2d outside the spike ticket.
 
## Testing
 
- `bloc_test` for every Cubit/Bloc.
- **Golden tests** for `BookSpine`. Generate and compare them on Linux (CI runs on ubuntu). Regenerate with `flutter test --update-goldens`.
- Widget test for the Add book flow.
- Never hit the real Google Books API in tests. Mock HTTP.
- Repository rules (transitions, desk limit, default pile) have unit tests.
 
## Out of scope
 
Backend/sync, reading session timer, wishlist, store release. Don't add them.
 
