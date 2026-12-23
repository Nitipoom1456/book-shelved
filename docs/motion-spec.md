# Motion spec

How every motion in Gong Book behaves, written as numbers so code can match it. `AppMotion` in `lib/core/design_system/` mirrors the token names below one to one. Feature code uses the tokens, never raw durations, curves or springs.

Physics moments use fake physics: `SpringSimulation` driven by an `AnimationController`, not a physics engine. Smash (moment 8) is the one exception: it runs forge2d for the scattered books.

## Principles

- **The pile is physical.** Things that live in the pile (spines) move with springs. Things that are UI (labels, sheets, chips) move with curves.
- **Fast in, calm out.** Entrances decelerate, exits accelerate and are shorter than entrances.
- **One signature moment at a time.** When a spring moment plays, nearby UI only fades.
- **Reduce motion is a first-class mode.** Every moment below has a calm fallback. When `MediaQuery.disableAnimations` is on, springs become `springCalm`, rotations and bounces are dropped, and movement becomes a cross-fade or a short slide.

## Tokens

### Durations

| Token | Value | Use |
| -- | -- | -- |
| `instant` | 100 ms | press feedback, focus ring |
| `quick` | 150 ms | small fades, label in/out, chip changes |
| `standard` | 250 ms | most UI transitions, sheet close, reduce-motion fallbacks |
| `emphasized` | 400 ms | hero, sheet open, desk exit |
| `slow` | 600 ms | number roll on the height counter, new-book fall |

### Curves

Cubic bezier control points `(x1, y1, x2, y2)`.

| Token | Control points | Use |
| -- | -- | -- |
| `standard` | 0.4, 0.0, 0.2, 1.0 | things that move from one place on screen to another |
| `emphasized` | 0.2, 0.0, 0.0, 1.0 | hero and other signature moments, long tail |
| `enter` | 0.05, 0.7, 0.1, 1.0 | things that appear (decelerate) |
| `exit` | 0.3, 0.0, 0.8, 0.15 | things that leave (accelerate) |
| `fall` | 0.55, 0.085, 0.68, 0.53 | gravity, the new book falling before it lands |

### Springs

Values are `SpringDescription(mass, stiffness, damping)`. Settle time and overshoot are for a unit step from rest, measured to within 2 %.

| Token | Mass | Stiffness | Damping | Damping ratio | Settles in | Overshoot | Use |
| -- | -- | -- | -- | -- | -- | -- | -- |
| `springSoft` | 1 | 180 | 22 | 0.82 | ~540 ms | 1 % | pile collapse, neighbors settling |
| `springBouncy` | 1 | 260 | 14 | 0.43 | ~800 ms | 22 % | drop onto desk, new book landing |
| `springSnappy` | 1 | 600 | 46 | 0.94 | ~300 ms | 0 % | lift, focus grow, return to slot, sheet release |
| `springWobble` | 1 | 140 | 9 | 0.38 | ~1.1 s | 27 % | pile wobble |
| `springCalm` | 1 | 300 | 35 | 1.01 | ~470 ms | 0 % | every spring when reduce motion is on |

## Moments

### 1. Pile wobble on swipe

| Property | Value |
| -- | -- |
| Trigger | the one-finger horizontal drag that switches piles (moment 13, YEY-83), anywhere on the screen: the lean is its feedback. Vertical drags scroll; the gesture arena picks whichever axis passes the touch slop first. |
| Rest pose | each spine has a stable rotation in −1.5°…+1.5° and x offset in −12…+12 px, seeded by book id. Never re-rolled. |
| Sway | one value for the whole pile in −1…+1. Each spine adds `sway × amplitude × max` on top of its rest pose. |
| Drag | the sway follows the finger: `target = tanh(dragDistance / 160 px)`, so it approaches but never reaches full tilt. It eases toward the target with `springSnappy`. |
| Release | the sway springs home to 0 with `springWobble`, starting from the drag's velocity plus a fling impulse of `clamp(velocity / 4000 px/s, −1, 1) × 18 /s`. Shown values are clamped to −1…+1, so the pile never tips over. |
| Max rotation | 3° on top of the rest pose |
| Max sway | 6 px horizontal, same sign as rotation |
| Height | higher spines sway more: amplitude goes from 1 at the top of the pile to 0.3 at the bottom, linearly by row |
| Spring | one `AnimationController.unbounded` for the pile; spines only read it, so only built (visible) spines do any work |
| Lag | spine *n* rows from the row under the finger follows 12 ms × *n* later, capped at 96 ms, so the wave travels outward from the touch |
| Reduce motion | no wobble: spines stay at their rest pose. The drag still switches piles. |

In code: `PileSway` (`lib/features/pile/pile_sway.dart`) and `AppMotion.wobble*`.

### 2. Focus line

| Property | Value |
| -- | -- |
| Line | horizontal, at 50 % of the pile viewport height. Never drawn. It leaves the middle only near the floor (Reach). |
| Focused spine | the spine whose vertical bounds contain the line. Hysteresis 4 px so a spine on the line does not flicker. When the line is above or below the pile (a short pile), the nearest spine is focused, so even one book gets a label. A gap closing behind a book that left is never focused. |
| Reach | every spine, the top and the bottom one included, can be put on the line. Above the pile the scroll view has room, so scrolling up brings the top spine down to the middle. The screen still opens with the top of the pile just under the desk (`spacing/xl` below the viewport top). Below, the scroll ends when the pile stands on the floor (moment 17), so the line comes to the books instead: once the pile is on the floor, the last stretch of scrolling holds the pile still and moves the line down until it sits on the bottom spine. A short pile always stands on the floor; scrolling moves the line from its top spine to its bottom one. |
| Grow | scale 1.0 → 1.06 around the spine center, `springSnappy`. The spine that loses focus scales back with the same spring. |
| Label place | one glass label for the whole pile, vertically centered on the line (it follows the line down near the floor), right-aligned to the screen margin, at most `size/focus-label-max-width` wide. Spines take most of the screen width, so the label floats over the right end of the spine rather than beside it. It ignores touches, so the spine under it still takes taps and drags. |
| Label in | opacity 0 → 1 and x +8 → 0 px, `quick`, `enter` |
| Label out | opacity 1 → 0, `instant`, `exit`. No slide. |
| Label content | title (Heading/Book title, max 2 lines, then ellipsis) + "ดอง N วัน" · author (Body/Secondary, 1 line, then ellipsis). The days come first so a long author name never cuts them off. |
| While dragging | the label fades out while a spine is lifted and comes back when it lands or returns |
| Screen readers | the label is hidden from them; each spine is already a button named after its book |
| Haptic | `Haptics.selection` each time the focused spine changes, at most once per 60 ms |
| Reduce motion | no scale, label cross-fades with `quick` |

In code: `AppMotion.focus*`, `PileLayout` (geometry and `focusedRow`), `FocusLabel`.

### 3. Spine → detail (hero)

| Property | Value |
| -- | -- |
| Duration | `emphasized` both ways |
| Curve | `emphasized` both ways |
| Shape | the horizontal spine rect rotates −90° and morphs into the cover rect (size and corner radius from `radius/xs`, the spine's own ends, to `radius/md`) |
| Fill | spine color holds until 30 %, cover image cross-fades in between 30 % and 70 %. A book with no cover cross-fades to its title card (spine color + title). |
| Aging | the spine's dust, fade and yellowed pages wipe off between 0 % and 70 %, so the cover lands clean |
| Background | glass background tinted from the cover fades in with `standard`, starting at 100 ms |
| Content | title, author and the "214 days" hero number slide up 16 px and fade in, `standard`, `enter`, staggered 40 ms, starting when the hero lands |
| Pile | stays in place under the detail page, no scale. The detail route is not opaque: the glass blurs the pile behind it. |
| Back gesture | iOS: a swipe from the left edge (20 px, or the safe area if wider) drives the transition backwards and the hero follows the finger. Android (YEY-56): the predictive back gesture does the same from either edge. The system commits after a short swipe, so the preview runs ahead of the finger: route value = `1 − decelerate(progress)`, which leaves the page at about 60 % at 30 % of the swipe and gone at half. Letting go flies the cover on from where it is; cancelling plays the way in from there. The back button, and a swipe under reduce motion, pop without a preview. |
| Reduce motion | no rotation or morph, the detail page cross-fades in with `standard` |

In code: `AppMotion.hero`, `heroCurve`, `heroCoverFadeStart`, `heroCoverFadeEnd`, `heroBackgroundDelay`, `heroBackgroundFade`, `heroContentRise`, `heroContentStagger`, `heroContentFade`, `heroReduced`, `heroBackPreviewCurve`. The shuttle is `SpineCoverShuttle`.

### 4. Long-press → drag to desk

Works the same on a pile spine and on a desk cover (dragged back to the pile).

| Property | Value |
| -- | -- |
| Press timeline | a tap shorter than 150 ms opens the book. At 150 ms the spine **jiggles** (`Haptics.light`): ±2°, 2 damped cycles over `standard`. At 450 ms it **lifts**. Letting go between 150 and 450 ms only jiggles. Moving more than the touch slop before the lift hands the gesture to scroll or wobble. |
| Lift | scale 1.0 → 1.08, rotation to 0°, shadow from none to `elevation/high`, `springSnappy`. `Haptics.medium` when the lift starts. |
| Drag | spine follows the finger 1:1. Tilt = horizontal velocity / 2000 px/s × 8°, clamped to ±8°, eased with `springSnappy`. |
| Gap | the slot the spine left stays open while dragging |
| Desk hover | desk border becomes `color/accent/primary`, desk scales to 1.02, `standard` |
| Drop on desk | spine flies to the free desk slot with `springBouncy` and turns into the desk card: it rotates upright (−90°) and shrinks to the card height while the cover cross-fades in between 30 % and 70 % of the flight. `Haptics.medium` on contact. The status becomes `reading` as soon as it is dropped. |
| Pile collapse | the gap left by the book closes: its height animates to 0 with `springSoft`, so the spines above fall into it together. |
| Desk full | while hovering, the desk count is replaced by "Your desk holds 3 books" in `color/state/danger`, with no accent border. On drop the desk shakes x ±8 px, 3 cycles over `standard`, and the spine returns with `springSnappy`. |
| Back to the pile | a desk cover dropped on the pile sinks y +24 px and fades out, `standard`, `exit`; the book reappears in its dong-age slot. Dropped anywhere else it returns to its desk slot with `springSnappy`. |
| Screen readers | a pile spine has the custom action "Start reading", a desk book "Put back on the pile". |
| Cancel | released outside the desk: the spine returns to its slot and rest pose with `springSnappy`; the shadow fades out on the way |
| Reduce motion | no jiggle, no tilt, no shake, no bounce (`springCalm`). The pile gap closes over `standard` with the `standard` curve. |

In code: `AppMotion.press*`, `jiggle*`, `liftScale`, `dragMaxTiltDegrees`, `dragFullTiltVelocity`, `deskHover*`, `deskShake*`, `deskLandCoverFade*`, `deskSink*`, `pileCollapseReduced`. The gesture is `SpinePressGestureRecognizer`, the drag is `DeskDrag`.

### 5. New book drops onto the pile

| Property | Value |
| -- | -- |
| Start | the new book's slot comes from the pile order. In `default` order that is its dong age: the top slot for a book bought today, a lower one for a back-dated purchase. In `custom` order the new book goes on top. If the slot isn't on screen, the camera first scrolls until the slot sits on the focus line (`emphasized`). In a scattered pile the new book falls in with physics instead (moment 8). |
| Fall | from 120 px above the top of the viewport to the book's slot, `emphasized`, `fall` curve. Rotation from ±6° (seeded) to the book's rest pose. Spines above the slot move up to make room with `springSoft`. Spines below the slot stay where they are: the scroll position follows the opening gap, so only the spines above move. |
| Landing | on contact a `springBouncy` impulse on y (8 px) settles the spine. `Haptics.medium` on contact. The whole pile sways a little from the slot: a `springWobble` impulse on the wobble spring, toward the side the spine tilted from. |
| Neighbors | the 3 spines below the slot dip and wobble: y +3 px and a `springWobble` impulse at 100 %, 60 % and 30 % |
| Height counter | rolls to the new value, `slow`, `standard` |
| Reduce motion | the new spine fades in and slides down 16 px, `standard`, `enter`. Neighbors don't move. The camera jumps instead of scrolling. The haptic still plays. |

In code: `AppMotion.landing*` and `AppMotion.impulseForPeak`, `Landing` (`lib/features/pile/landing.dart`), `PileSway.nudge`. The drop starts from `PileCubit.justAdded`, a one-shot signal, so reloading the pile never replays it.

### 6. Finish book → leaves the desk

A book is no longer in the pile once it's on the desk. Finishing or DNF removes it from the desk.

| Property | Value |
| -- | -- |
| Finished | the gong (moment 11) plays on the detail page, on the tap, then the rating sheet rises and the book flies up to the shelf (moment 22). No haptic or sound here: the gong already played them. |
| DNF | desk card sinks and fades: y +24 px, opacity 1 → 0, `standard`, `exit`. No haptic. |
| Desk | remaining desk cards close the gap with `springSoft`. The empty slot fades in with `quick`. |
| Counters | "finished" count rolls with `slow` |
| Reduce motion | cards fade out with `standard`, the gap closes without a spring |

### 7. Sheets (add book, confirm)

| Property | Value |
| -- | -- |
| Open | slide up from the bottom, `emphasized`, `enter` |
| Close | slide down, `standard`, `exit` |
| Scrim | `color/scrim`, fades with the same duration as the sheet |
| Drag to dismiss | dismiss when released below 30 % of its height or faster than 700 px/s downward. Otherwise snap back with `springSnappy`. |
| Keyboard | sheet content follows the keyboard inset with no extra animation |
| Platform | the route transition itself comes from `core/design_system/platform/`; these numbers apply to the custom sheets |
| Reduce motion | cross-fade, `standard` |

### 8. Smash: the pile falls and books scatter

The one moment that uses a real physics engine: forge2d (Box2D). The world steps only while something moves and is dropped from the ticker once every body sleeps and the last particle is gone.

| Property | Value |
| -- | -- |
| Build-up | for 300 ms the whole pile leans over to the right around its bottom-right corner, easing in to 3°, with a tremor of up to 0.6° (5 cycles) that grows as it goes. Then it falls from the leaning pose. |
| Slow start | the first 200 ms of the fall run at 30 % speed, easing back to full speed (`exitCurve`). Only the time fed to the world changes; the fixed step stays 1/60 s. |
| Start | every book becomes a body. Books on screen start at exactly the pose they had in the pile (sway included). Books off screen, above or below, stack on above the top of the pile in pile order, so the hidden part of the pile comes down from above. Scale 100 px per meter, gravity 4000 px/s², at most 8 steps per frame. |
| Bodies | the bottom-most 30 books on screen are fully simulated. The rest are cheaper bodies that meet only the floor and the walls, so they still land in real places. A cheap body that would start more than 160–320 px (seeded) above the screen starts there instead, out of sight, so it lands within the 1.5 s. |
| Tip | the pile turns over at 3.5 rad/s around its bottom-right corner; the turning arm counts up to 320 px. Each book gets a seeded kick of up to 900 px/s (sideways either way, and upward) and a seeded extra spin of up to ±6 rad/s, so books tumble end over end. |
| Weight | a book's weight runs from light (14 px thick) to heavy (56 px, page count via `SpineMetrics`). Heavy books grip and bounce less: friction 0.5 → 0.9, restitution 0.3 → 0.08. Damping is the same for every book (linear 0.4, angular 0.6), so a heavy book never falls slower. Density 1, so mass also follows size. Weight also makes a landing feel harder. |
| Depth | books are spread over 3 seeded depth layers. A book collides with the floor, the walls and the books in its own layer, and passes in front of or behind the others. |
| World | wider than the screen: the side walls stand where every book still fits on screen at the smallest zoom, `(screen width − 2 × 24) / 0.4` wide, centred. Books really land off screen; there is no heap. |
| Landing | each book's first contact faster than 300 px/s is a landing. Its strength is `speed / 1800` (at most 1) × 0.5–1 by weight. |
| Haptics | one per landing, light / medium / heavy by strength (above ⅓ medium, above ⅔ heavy), at most 6 per smash or drop. |
| Thud | one per smash or drop, at the first landing, louder with strength (40–100 %). It follows the Sound setting (`gong_sound_on`). The sound and its licence: `docs/sound.md`. |
| Camera shake | each landing shakes the camera (not the widgets) up and down: up to 6 px × strength, 3 cycles over 320 ms, fading out. A stronger landing restarts it. |
| Dust | each landing puffs `round(8 × (0.2 + 0.8 × age))` motes of `color/spine/dust` sideways from the contact point (up to 140 px/s), 3 px growing ×2.5 and fading over 700 ms. At most 60 at a time. |
| Pages | a landing stronger than 0.4 lets a page (`size/scatter-page`, `color/spine/page-block`) pop up and flutter down, swaying 28 px at 1.4 Hz and tumbling, falling at 90 px/s, gone after 1.4 s. At most 4 per smash. |
| End | the world freezes when every body sleeps, or 1.5 s after the fall starts at most. Positions are saved per pile on the device (`pile_scatter`, never synced, off-screen positions included) and restored, asleep, on the next launch. |
| Camera | once the books settle, the camera zooms out to fit every book (`emphasized`, `emphasizedCurve`), never past 1x and never below 0.4x, 24 px clear of the sides and the action bar. The floor stays on its line, so the books stay on the theme ground. A restored scatter opens already fitted. |
| Zoom | pinch from 0.4x to 2x; the floor stays put while pinching. A double tap on empty space toggles between fit-all and 1x (and 2x when fit-all is 1x). A double tap on a book is just a tap, so taps on books are never delayed. |
| Pan | one finger pans while there is more to see than the screen. When everything is already on screen, a horizontal swipe nudges every book by 25 % of the swipe velocity (at most 600 px/s) instead. The floor never rises above its line. |
| While scattered | tap, hold to jiggle and lift work at any zoom; a lifted book grows from its zoomed size to `liftScale`, and flies home to it. Smash is off until every book is back on the pile; Default, Shuffle and Re-arrange gather them (moment 9). A new book falls in from 120 px above the top of what is on screen, at a seeded x on screen and ±15° tilt. |
| Low end | dust and pages are not drawn when `GlassQuality` is solid. |
| Reduce motion | no physics, shake, dust, pages or camera animation. The pile cross-fades (`standard`) into a loose grid of standing spines: rows from the floor upward, 12 px gaps, ±2° seeded. When the rows would reach the action bar, the grid spreads across the whole world instead, and the camera jumps straight to fit-all. A new book fades into the next grid spot. Swipes don't nudge. |

In code: `AppMotion.smash*`, `ScatterWorld` (forge2d), `ScatterLayout` (walls, weight, build-up, tip, layers, grid, drop, bounds), `ScatterCamera`, `ScatterParticles`, `ScatterView`. `PileCubit.smash` starts it; `defaultOrder`, `shuffle` and `gather` (moment 9) leave it. Books gathered from a zoomed scatter fly at screen size from where they appear. A floor book left behind by a partial gather is kept inside the screen width in the pile.

### 9. Arranging the pile

Default, Shuffle and gathering a book off the floor move every book from where it is now to its new place. Books are matched by id between the old and the new layout (`PileFlight`), so a book can fly from the scatter into the pile, or from one slot to another.

| Property | Value |
| -- | -- |
| Flight | each book on screen (or landing on screen) flies on its own `springSoft` from its current pose to its new one; the angle takes the shorter way round. Books that move less than 0.5 px and 0.005 rad stay put. |
| Order | bottom-most landing spot first, 16 ms apart, at most 320 ms for the whole pile |
| Arc | a seeded sideways bow of up to 48 px, full at 240 px of vertical travel and less below that |
| Camera | the pile starts at its resting top after every arrangement |
| Re-arrange | spines jiggle ±1.5° every 260 ms while editing. A drag lifts the spine at once (`liftScale`), and the others slide aside with the list's own reorder motion. Tap, the focus label and drag to desk are off. Screen readers get Move up and Move down. |
| Gather | in Re-arrange a tap on a floor book flies it onto the top of the pile; the rest stay on the floor. Done saves both. |
| Reduce motion | no flight or jiggle. The new layout cross-fades in (`standard`). |

In code: `AppMotion.arrange*`, `AppMotion.rearrange*`, `PileFlight`, `PileFlightLayer`, `PileActionBar`.

### 10. Splash: the logo's pile grows into your pile

The native splash and the first Flutter frame look the same: `color/brand/ci` with the mark in `color/brand/on-ci`, `size/splash-mark` wide, centred on the whole screen. Light and dark are the same. Design: YEY-65 on the Claude Design canvas.

| Property | Value |
| -- | -- |
| Hold | at least 600 ms, at most 1.2 s, counted from app start. It ends at 600 ms once the pile and the desk have loaded and the desk covers stored on the device are precached (`CoverThumbnail.precache`), or at 1.2 s whatever is left. Network covers start loading at the same time but are never waited for: `NetworkImage` has no disk cache, so they would hold every cold start to 1.2 s. Spines paint their colour, never an image, so the pile itself waits for nothing. |
| Grow | 0–400 ms, `emphasized`. The 4 logo books become the top 4 spines: book 4 (the top one) → the top spine … book 1 → the 4th. Each morphs its rect (centre, length, thickness, corners) and turns from 0 to the spine's rest pose. The page block goes from 12.6 px to 10 px and closes its gap. |
| Colour | 120–280 ms, linear. `color/brand/on-ci` → the spine's colour, aging included; the page block → `spine/page-block`. The headband, bottom edge, dust and shadow fade in with it. |
| Background | 0–400 ms, `standard`: `color/brand/ci` → `color/bg/canvas` (`night/950` in dark). |
| Rest of the pile | from 120 ms, 16 ms apart top-down, at most 96 ms of stagger. Each spine rises 160 px on `springSoft` and fades in over `quick`, `enter`. |
| Landing | at 400 ms the logo books hand over to the real spines. The pile dips with a `springBouncy` impulse that peaks at 4 px and sways with a `springWobble` nudge at 15 % of the new-book one (≈ 0.9 px). No haptic. |
| Chrome | 450–700 ms, `enter`: header, desk, action bar, focus label, add button, the empty state. |
| Done | 900 ms. The splash is gone and touches reach the pile; before that they are ignored. The focus grow starts now. |
| Fewer books | 1–3 books: the top logo books grow into the spines there are, the others fade out (`quick`, `exit`). An empty pile fades all 4 out. |
| Cross-fade | reduce motion, a scattered pile, a pile that failed or hasn't loaded at 1.2 s: the splash fades out over the ready page, `standard`, `standard` curve. |
| Covers | a desk cover that arrives after the hold fades in over its placeholder, `quick`, `standard` curve (`AppMotion.coverFade`). A cover already in the cache shows at once. |

In code: `AppMotion.splash*`, `AppMotion.coverFade*`, `SplashCubit` (hold), `SplashTimeline` (every track above as a function of time), `SplashReveal`, `SplashOverlay`, `SplashPainter`, `BrandMark`. The native splash comes from `flutter_native_splash.yaml`; its images are drawn by `BrandMarkPainter` with `flutter test tool/render_brand_images.dart` (also run by `make icons`), then `dart run flutter_native_splash:create`; it re-indents `ios/Runner/Info.plist` and adds `UIStatusBarHidden`, so revert that file.

### 11. Finish a book: the gong

The app's signature reward. t = 0 is the tap on "Finished it"; the gong rings once the book is saved as finished, so a failed save rings nothing. Opening a book that is already finished never rings.

| Property | Value |
| -- | -- |
| 0 ms | `Haptics.heavy` and the gong sound (moment 11 sound, below). The sound peaks within 20 ms. |
| Cover strike | the cover dips to scale 0.97 over `instant` (`exit`), then springs back to 1 with `springBouncy` |
| Swing | the cover rotates around the middle of its top edge: a `springWobble` impulse that peaks at 2° |
| Rings | 3 rings, `size/gong-ring-stroke` (2 px) in `color/accent/pickle`, the cover's shape. Each grows from scale 1 to 1.5 and fades from 0.7 to 0, `slow`, `enter`, starting at 0, 120 and 240 ms. |
| Buttons | "Finished it" and "Give up" fade out from 150 ms, `quick`, `exit` |
| Finished date | from 400 ms, rises 16 px and fades in, `standard`, `enter`. Rating from 440 ms, Notes from 480 ms. |
| Sound | `assets/audio/gong.m4a`, 0.95 s, ambient audio session: the silent switch mutes it and other audio keeps playing. Settings › Sound turns it off; the haptic and the animation still play. Source: `docs/sound.md`. |
| Rating sheet | `finishSheetDelay` = 700 ms after the tap, once the rings have spread, the rating sheet rises (moment 22). |
| Reduce motion | no strike, swing or rings. The content cross-fades with `standard`. Haptic and sound still play. |

In code: `AppMotion.gong*`, `GongCover` (strike, swing, rings), `RiseIn`, `DetailActions`; the detail page rings `Gong` when the book goes from reading to finished.

### 12. Theme backgrounds

The background behind the pile (YEY-34). It is ambient: slow, quiet, and never in the way of the books.

| Theme | Motion |
| -- | -- |
| Paper | none |
| Dusk | three glows drift on slow sine paths, one loop about every 2 minutes (time × 0.05 in the shader) |
| Rain | each streak falls at 35–60 % of the screen height a second, leaning 6 % to the right |
| Cozy Library | motes rise 1–3 % of the screen a second, sway 12 px on a 20 s sine and twinkle |
| Christmas | flakes fall 5–9 % of the screen a second and sway 6–18 px; the lights twinkle on a 2.4 s cosine, each bulb out of step (moment 16) |
| My theme, a mix (YEY-45) | the motion of the chosen background. Snow falls like the Christmas flakes |
| My theme, a photo | none |

- **Stops** (holds its current frame) with reduce motion, when the app is not in the foreground, when glass is `solid` (YEY-23), and while another page is on top of the pile, the see-through book detail page included. It picks up where it stopped.
- In the Settings theme picker only the chosen tile moves; the others show their first frame. In the theme editor the page itself is the preview and moves; its tiles are still. A choice there shows at once, with no fade.
- Particles are a fixed list made once per theme (90 streaks, 40 motes, 110 flakes). Their positions are worked out from the time, so a frame allocates no particles.
- Switching theme cross-fades the palette with the theme animation; the background swaps halfway through.

In code: `ThemeClock` (the clock and the stop rules, shared by the backdrop and the decorations of moment 16), `ThemeBackdrop`, `BackgroundPainter` and its themes in `core/design_system/themes/`. The per-theme numbers live in the painters, next to the drawing they belong to.

### 13. Swiping between piles

Each pile is a page (YEY-25). The counter and the pile slide together; the tabs, the desk and the add button stay put, because the desk is shared by every pile. Since YEY-83 a one-finger sideways drag **anywhere on the screen** turns the page: on the pile, the desk, the tab row or the empty space around them.

| Property | Value |
| -- | -- |
| Follow | the page follows the finger 1:1. Every pile on screen leans with it at the same time (moment 1), so the drag feels like pushing the pile. |
| Turn | on release, the page turns to the next or previous pile when it has moved at least `pileSwipeTurn` = 35 % of the width from where it started, or when the finger leaves faster than `pileSwipeFling` = 800 px/s in that direction. A fling in the direction of the drag turns; a fling against it returns to the pile the drag started on, so a fast flick back undoes a long drag. |
| Spring back | anything less returns to the pile it started on. The pile's lean springs home with its wobble (moment 1). |
| Settle | the page eases the rest of the way in `AppMotion.standard` with `standardCurve`. With reduce motion it jumps. The drag itself always follows the finger. |
| Ends | the first pile and the finished shelf (moment 22, after the last pile) are the ends: the page stops there (clamped, no stretch or glow), and only the lean answers the drag. |
| Shelf chrome | the desk, the season card, the counter's slot and the add button fade with the page as it turns to the shelf: opacity `1 − t`, where t runs from 0 on the last pile to 1 on the shelf. Past 0 they take no touches; on the shelf screen readers skip them. |
| Cancel | a cancelled pointer (the Android back gesture takes it mid-drag) settles on the pile the drag started on. |
| Zoom | the zoom is shared by every pile, so during the drag both piles show at the same zoom. When the page turns on release, the zoom eases back to 1× alongside the page in `AppMotion.standard` with `standardCurve` (with reduce motion it jumps), so the next pile lands at 1× (moment 18). A drag that springs back keeps the zoom. |

Who owns a one-finger drag, by where it starts:

| Where the finger lands | What a drag does |
| -- | -- |
| Anywhere, moving sideways first | turns the page (this moment) |
| Anywhere, moving up or down first | scrolls the pile. The arena picks whichever axis passes the touch slop first. Pulling down past the top syncs while account sync is on (YEY-41): the platform refresh spinner under the desk, `Haptics.light` as it starts, and a message only when it fails |
| A spine, held 450 ms first | lifts it to drag to the desk (moment 4), on any pile |
| A long row on the shelf | keeps its drag: it scrolls the row sideways (moment 22). Swipe above or between the rows to turn the page |
| A smashed pile | keeps its drags: it pans when zoomed in and nudges the books on release (moment 8). Swipe on the desk or the tab row to turn the page |
| Anywhere, while the pile on screen is being re-arranged | nothing: the swipe is paused across the whole screen until Done, so an edit is never lost to a stray sideways move. Tapping a tab still turns the page |
| The left and right system gesture insets | belong to the system back gesture. A drag that starts there never turns the page |

- The page view itself takes no drags (`NeverScrollableScrollPhysics`, with `ClampingScrollPhysics` as its parent for the ends). One `PileSwipeRecognizer` over the whole screen drives the `PageController`, and the piles follow it.
- Tapping a tab, creating a pile, deleting the open pile and adding a book to another pile all turn the page in `AppMotion.standard` with `standardCurve`. Further than one page, or with reduce motion, it jumps.
- A wish spine can be lifted too. Over the desk it reads "Buy it first", and on release the desk shakes like a full desk and the spine flies home.
- Only the pages on screen are built, so a pile off screen runs no sway, focus line or flight.

In code: `PileSwipe` (`lib/features/pile/pile_swipe.dart`: the recognizer, the 35 % rule, followers, kept areas and pauses), `_PilePane` in `pile_page.dart` (one `PileCubit` and `PileFlight` per page), `DeskDrag` (the desk refusals), `AppMotion.pileSwipe*`.

### 14. Bought it: a ghost turns real

A wish book (YEY-33) is a ghost spine (`docs/design-tokens.md` › Spine). "Bought it" on its detail page asks for the price, the date and the bought pile, then:

| Step | What happens |
| -- | -- |
| Leave | the detail page closes with its page transition only: the cover does not fly back (no hero), and the page keeps showing the wish until it is gone, so the book has one motion, the fall. The spine is gone from the wish pile, because the book now lives in the bought pile |
| Turn | the pile pages turn to the bought pile, as in moment 13 |
| Fall | the book drops in exactly like a new book (moment 5). While it falls it turns from ghost to real: the see-through fill becomes solid, the dashed outline fades and the shadow comes in, all following the fall's progress |
| Reduce motion | the moment 5 fade-in, and the ghost cross-fades to the real spine over the same `standard` duration |

- Into a scattered pile the book falls in with physics (moment 8) and is solid from the start.
- Adding a book with "Want it" drops a ghost onto the wish pile with the same moment 5 fall; it stays a ghost.

In code: `BookDetailState.purchased` (freezes the page and turns the cover hero off), `PilesCubit.arrive(book, bought: true)`, `Landing.ghost` (1 − fall progress), `SpineGhostScope` (overrides the ghost of the spine under it), `SpineGhost` (the ghost values).

### 15. Over the cap: the book rolls to the floor

A free pile holds as many books as `EntitlementService.maxBooksPerPile` says (YEY-36). Adding a book is never blocked: the books past the cap lie on the floor beside the pile.

| Step | What happens |
| -- | -- |
| Who goes | the pile keeps its first books by `addedAt` (`Book.byArrival`); the later ones go to the floor. So the book you just added is the one that rolls off, whatever its slot. When a book leaves the pile, the first one on the floor climbs back. |
| Land | the new book first drops onto the pile exactly like moment 5 (it is held on the pile until the drop and the bounce finish) |
| Roll off | then it flies to the floor with the moment 9 flight (`PileFlight`), and the pile closes the gap it left with `springSoft` |
| On the floor | books stand upright beside the pile, the first on the right, the next on the left, each step outward; when neither side has room a new row starts one spine length higher. Each leans up to ±2° (seeded, `smashGridMaxRotationDegrees`). They stay usable: tap opens the detail, a long press lifts them to the desk. |
| Card | "Your pile is taller than the app allows" appears under the action bar once the book is on the floor, grows in with `standard`, and can be closed until the floor empties |
| Lifetime | turning Lifetime on (or off) moves the books between the floor and the pile with the same flight; the camera returns to the top as after every arrangement |
| Reduce motion | the drop is the moment 5 fade-in, then the book is on the floor with no flight |

The floor is under the bottom of the pile, so in a tall pile the rolling book leaves the screen downwards. The card says where it went.

In code: `PileCubit.justAdded`, `PileView.onLanded`, `PileCubit.landed`, `PileState.overflow` and `spilled`, `OverflowLayout`, `OverflowCard`.

### 16. Christmas: snow settles, the pile is a tree, Santa on the desk

The Christmas theme dresses the pile page (YEY-78). Every piece runs on the theme clock, so it stops and holds its frame under the same rules as the background (moment 12). With reduce motion or `solid` glass it is drawn still: full snow caps, lights at full glow, Santa at rest.

| Piece | Motion |
| -- | -- |
| Snow cap | a bumpy cap of snow grows on the desk card's top edge and on the top book: 0 to 8 px over 40 s, easing out (`1 − (1 − t)²`), then stays |
| Cap falls off | when the order of the pile changes (a book added or removed, Default, Shuffle, Re-arrange, gathering after Smash), the cap on the top book bursts into 10 flakes that scatter and fall for 0.7 s, then grows again from nothing. The desk cap stays. |
| Lights | the garland bulbs, the star and the lights at the top twinkle on a 2.4 s cosine between 55 % and 100 % glow, each bulb out of step |
| Santa | holds the desk card's top edge. Every 5 s he pulls himself up 8 px (easeOut over 10 % of the loop), sinks 5 px (easeInOut), then slides back down (easeIn). The loop is the ticket's 4–6 s; the canvas frame says 8 s. |
| Santa wave | tapping his head raises his right mitten and waves it twice over 0.9 s, with a light haptic and no sound |
| Smash | the scattered books are bare. The decorations come back when the pile reforms, each with its book as it lands, and the top cap starts again. |

In code: `ChristmasLayer` (one repaint boundary on the theme clock), `SnowCapTimeline`, `ChristmasTreeRow`, `ChristmasSanta` in `core/design_system/themes/christmas/`.

### 17. The floor: the pile lands above the add button and shakes on a hard landing

The pile stands on a floor 16 px above the top edge of the add button (YEY-79): `bottom safe area + 16 (FAB margin) + 4 (half the padding the 48 px tap target adds) + 40 (size/add-button-height) + spacing/lg`. The theme ground starts from the same line, so the Christmas snowbank's ridge meets the bottom book (`floorInset` on `BackgroundPainter.paint`). Scattered books after Smash and books over the cap lie on the same floor.

| Property | Value |
| -- | -- |
| Landing | a fling down that would carry the pile past the floor stops there: the pile lands and the fling ends. Scrolling on from the floor moves the focus line down (moment 2). |
| Trigger | the speed at the moment the pile lands. Below 1000 px/s nothing happens, so a slow arrival is calm. A drag that pushes the pile onto the floor never shakes it, nor does the camera, nor a fling up to the top. |
| Strength | `clamp(speed / 4000 px/s, 0, 1)`. Tuned on the emulator, where an 850 px swipe lands at about 900 px/s over 200 ms, 1600 over 150 ms, 2800 over 100 ms and 3800 over 80 ms. |
| Sway | a `springWobble` impulse of `strength × 14 /s` on the pile sway from the bottom row, toward the side the bottom book leans. Upper books sway more (moment 1, Height). |
| Squash | the pile squashes toward the floor line and springs back with `springBouncy`, peaking at `strength × 2.5 %` of its height |
| Haptic | by strength: up to ⅓ `Haptics.light`, up to ⅔ `Haptics.medium`, above `Haptics.heavy` |
| Reduce motion, Re-arrange | the haptic only |

In code: `PileFloorPhysics` (stops the fling and reports its speed), `PileLayout` (`floor`, `landsAt`, `travel`, `lineAt`), `PileAddButton.floorInset`, `AppMotion.floorShake*` and `floorSquashPeak`.

### 18. Zooming the pile: pinch, double-tap, the whole pile on one screen

The normal pile (not scattered) zooms out until the whole pile fits on the screen and in to 2× (YEY-81). The pile is laid out in a viewport `1 / scale` as tall and wide, then scaled back onto the screen. The scroll view still builds only the spines that are on screen, and the floor stays on its line, because the top and bottom insets are divided by the scale too.

| Property | Value |
| -- | -- |
| Range | from the whole pile (`fit`) to `pileMaxZoom` = 2×. `fit = min(1, (pile area with the desk's room − bottom inset − top gap) / pile height)`. With no lower limit, a pile that already fits has `fit` = 1. |
| Pinch | two fingers anywhere on the pile. The pinch takes the gesture as soon as a second finger touches, so two fingers always beat scroll, sway, tap and lift. A pinch that starts after a scroll or lift has already taken the first finger is ignored. Two fingers are one recognizer for zoom and turn (moment 19): once they have moved past the slop, a change in finger distance of more than `kScaleSlop` makes it a zoom, and a sideways shift of their midpoint of more than `kPanSlop` makes it a turn. The choice holds until the fingers lift. |
| Past the ends | `pileZoomRubber` = 0.3 of the extra pinch, then on release a `springSoft` back to the end. Under reduce motion the pinch stops at the ends. A release within `pileZoomSnap` = 0.05 of 1× snaps to 1×. |
| Double-tap | on empty space beside the pile, so a tap on a spine opens it without waiting. From 1×: to `fit`, or to 2× when the pile already fits. From any other zoom: back to 1×. `springSoft`, `springCalm` under reduce motion, so it never overshoots. |
| Anchor | the focused book stays on the focus line. While zooming out, the line moves from the middle of the screen up to the top of the pile area, so at `fit` the pile rests on the floor and scrolling moves the focus line from the top book down to the bottom one (moment 2, moment 17). |
| Chrome | the desk, the season card, Santa, the action bar, the over-the-cap card and the Add button fade with `1 − hidden`, where `hidden = (1 − scale) / (1 − fit)`, through `pileZoomChromeFade` = `quick`. While hidden they take no taps. The desk's room goes to the pile in the same proportion. A lifted book brings the desk back, so it can still be dropped there (moment 4). |
| Height | the height number and count grow up to `pileZoomCounterGrow` = 1.4×, anchored top-start, by the same `hidden`. While a book is lifted it is back to its normal size, so it clears the desk. |
| Focus label | stays full size and follows the focused book's line on screen |
| Floor books | books left on the floor and books over the cap keep their distance from the pile and the floor, so they zoom with the pile |
| Cheap spines | below `pileZoomDetailFrom` = 0.5× the spines drop their dust specks and shadow. The aged cover and pages stay. |
| Back to 1× | before Default, Shuffle, Re-arrange, Smash, a new book landing, a change of pile or of the free cap, the pile jumps back to 1×. The turn (moment 19) lies flat at the same moments. |

In code: `PileZoom` and `PileZoomScope` (the zoom shared by the pile page), `ZoomBox` (lays out at `1 / scale` and paints scaled), `TwoFingerGestureRecognizer`, `PileLayout.focusLine`, and `BookSpine.detailed`.

### 19. Turning the pile: tilt the phone or drag with two fingers

The normal pile turns around its upright axis, up to ±35°, so you see the end of each book as well as its spine (YEY-82). It turns with the phone as a gentle parallax, or under two fingers, and always comes back to face you.

| Property | Value |
| -- | -- |
| Range | `pileTurnMaxDegrees` = 35° either way. Each spine turns about its own centre under a perspective of `pileTurnPerspective` = 0.001 (the `Matrix4` entry (3, 2)). At 0° (below 0.0001 rad) the transform is the identity, so a pile at rest is drawn exactly as before and the goldens do not change. |
| End face | the end nearest you shows a slice of the book: the page block with the cover boards along it (design-tokens › Spine › End face). It hinges on that end and folds back by 90°. It shows only once it faces you: under the perspective an end half a spine away from the centre faces you past `sin θ > pileTurnPerspective × length / 2` (about 8° for a 280 px spine), and it grows from nothing from there. |
| Two fingers | a sideways drag with two fingers turns the pile. Moving right brings the right end of the pile toward you. The turn follows the fingers, `tanh(distance / pileTurnDragDistance)` with `pileTurnDragDistance` = 200 px, so it slows as it nears 35° and never passes it. Zoomed in or out, the distance is divided by the zoom, so the turn feels the same. On release it springs back to the tilt's angle with `springWobble` (`springCalm` under reduce motion, so it never overshoots). Tilt samples that arrive meanwhile move the target, not the spring, so the release keeps its wobble. |
| Tilt | the gyroscope's turn rate about the phone's long axis, read at the game rate through `sensors_plus`. Each sample adds `rate × pileTiltGain × dt` (`pileTiltGain` = 1) to an angle that drifts back to 0 with a time constant of `pileTiltReturn` = 1 s, clamped to ±35°. So a tilt turns the pile and holding the phone still lets it come back to face you; it never drifts off. A gap of more than `pileTiltMaxGap` = 100 ms between samples is skipped. The pile follows the filtered angle with `springSnappy` as one continuous spring, so samples that come faster than frames never restart it, and a pile at rest is not redrawn. Tilting the phone's right edge away from you brings the pile's right end toward you. |
| Lag | upper books trail the lower ones by `wobbleLagPerRow` per row up to `wobbleMaxLag`, counted from the bottom book, the same lag as the wobble (moment 1). |
| Lie flat | before Default, Shuffle, Re-arrange, Smash, a new book landing, a change of pile or of the free cap, the pile jumps back to 0° together with the zoom (moment 18). A lifted book is drawn flat, so it pops straight as it lifts, while the rest of the pile keeps its turn. |
| Reduce motion | no tilt: the sensor is not read. The two-finger turn still works, without overshoot. |
| Landscape | no tilt: the sensor's axis is the phone's long axis in portrait, so the sensor is not read in landscape. |
| Setting | Settings › Motion › Tilt to turn the pile, on by default. Off, or under reduce motion, the sensor is not read and the pile faces you. |
| Sensor | read only while it can show: the setting is on, reduce motion is off, the app is in the foreground, no other page covers the pile, and a normal pile is on screen (not smashed, not being re-arranged). Otherwise the stream is cancelled and the pile turns back to 0°. |

Two fingers decide between zoom and turn once (moment 18), and two fingers never turn the page (moment 13): the second finger beats the one-finger swipe as it lands. A two-finger vertical drag does nothing.

In code: `PileTurn` and `PileTurnScope` (the turn shared by the pile page, with the lag), `TiltFilter`, `LaggedSpring` (the spring and lag shared with `PileSway`), `Turned` (the turned spine and its end face), `Tilt` and `SensorTilt` (`lib/core/motion/`), `TwoFingerGestureRecognizer`, `AppMotion.pileTurn*` and `AppMotion.pileTilt*`.

### 20. Wrapped: a story of your reading year

Wrapped (YEY-24) plays one slide at a time, like a story. Each slide starts with its heading, counts its big number up, then lets the lines under it rise in.

| Property | Value |
| -- | -- |
| Slide | `wrappedSlide` = 6 s, its progress bar filling linearly, then the next slide. The last slide stays. |
| Count-up | the big number (`type/display/story`) counts from 0 over `wrappedCount` (= `slow`) on `wrappedCountCurve` (= `emphasizedCurve`). Money counts in baht, height in cm or m. |
| Lines | after the count, each line fades in and rises `wrappedLineRise` = 12 px over `wrappedLineFade` (= `standard`) on `wrappedLineCurve` (= `enterCurve`), `wrappedLineStagger` = 60 ms apart (at most 8 lines are staggered). The heading, a cover and author names show at once. |
| Tap | the right two thirds go to the next slide, the left third back. A tap on the first slide restarts it. |
| Hold | a finger down pauses the slide; lifting it after a long hold resumes without moving on. |
| Swipe down | a downward fling closes Wrapped. |
| Paused | while held, while the share image is made and the share sheet is up, and while the app is in the background. |
| Reduce motion | no count-up and no rise: the slide fades in over `wrappedReduced` (= `standard`), and slides wait for a tap. With a screen reader on, slides also wait, and Next slide and Previous slide are buttons. |

In code: `WrappedPlayer`, `WrappedEntrance`, `WrappedSlideBody` and `AppMotion.wrapped*`.

### 21. Shaking the phone: a light shake wobbles, a hard shake smashes

Shake the phone and the pile answers (YEY-30): a light shake wobbles it, a hard shake smashes it as the Smash button does (moment 8).

| Property | Value |
| -- | -- |
| Sensor | the user accelerometer (gravity already removed), read at the game rate through `sensors_plus`. The detector works on the magnitude of the three axes. |
| Pulse | one rise of the magnitude above `shakeLightAcceleration` = 8 m/s² until it falls back below, keeping its peak. Only the pulses of the last `shakeWindow` = 800 ms count. |
| Light shake | `shakeLightPulses` = 2 pulses in the window. Strength = `clamp(peak / shakeHardAcceleration, 0, 1)`, so 8 m/s² gives 0.4. Light shakes fire at most every `shakeLightGap` = 300 ms while the shaking goes on. |
| Wobble | a `springWobble` impulse of `strength × shakeWobbleImpulse` (14 /s) on the pile sway from the bottom row, toward the side the bottom book leans, like a hard landing on the floor (moment 17) without the squash or a haptic: the phone in your hand is the feedback. |
| Hard shake | `shakeHardPulses` = 4 pulses that each peak above `shakeHardAcceleration` = 20 m/s² in the window. With Shake to smash on it smashes the current pile; with it off, or when the pile can't be smashed, it wobbles at strength 1. |
| Cooldown | after a hard shake nothing fires for `shakeCooldown` = 2 s, so one shake never smashes twice. |
| Busy | a shake does nothing while a book is lifted or flying home (moment 4), or while the pages are between two piles (moment 13), so it never scatters the pile under a drag or smashes the pile you are leaving. |
| Not a shake | walking (under 5 m/s²), a car's bumps and potholes (one or two pulses) and a jog's heel strikes (pulses about 360 ms apart, so 4 never fit in the window) at most wobble the pile. |
| Reduce motion | nothing: the sensor is not read. |
| Setting | Settings › Motion › Shake to smash, on by default. It switches only the smash; the wobble stays. Off and locked under reduce motion. |
| Sensor | read only while it can show: reduce motion is off, the app is in the foreground, no other page covers the pile, and a normal pile is on screen (not smashed, not being re-arranged). Landscape counts: unlike the tilt, a shake has no axis. |

The thresholds are first guesses from synthetic traces and still need tuning on a real iPhone and a real Android phone, and a walk with the phone in hand.

In code: `ShakeDetector`, `PileShake` and `PileShakeScope` (`lib/features/pile/pile_shake.dart`), `Shake` and `SensorShake` (`lib/core/motion/`), `AppMotion.shake*`.

### 22. Finish a book: the rating sheet and the flight to the shelf

After the gong (moment 11) the book goes up on the finished shelf (YEY-85). Design canvas frames: Finish, Shelf and PileMotion.

| Property | Value |
| -- | -- |
| Sheet | `finishSheetDelay` = 700 ms after the tap on "Finished it", a glass sheet rises with the standard sheet motion (moment 7): "One more done", 1 to 5 stars, a short note, and two buttons, Skip and Shelve it. Both stars and the note are optional. Skip, a swipe down or a tap outside saves nothing; Shelve it saves what was filled in. Either way the detail page then closes. |
| Flight | once the pile is back on screen, the desk cover flies to the shelf tab in the pile switcher: `shelfFlight` (`slow`, 600 ms) on `shelfFlightCurve` (`emphasized`), along a curve that bows `shelfFlightArc` = 80 px above the straight line, scaling 1 → `shelfFlightScale` = 0.6 and fading out over the last 20 %. It takes no touches. |
| Landing | the shelf tab pulses once: one pickle ring, the gong ring's scale and opacity (`gongRing*`). Then a toast says "X is on the shelf" with See shelf, for the standard 4 s. |
| See shelf | turns the page to the shelf; the new book wears a `color/accent/pickle` ring that fades over `shelfRing` = 1.2 s. |
| Shelf rows | one row per year, newest on top; a row wider than the screen scrolls sideways and fades out at its right edge over two screen margins. It keeps its drag from the pile swipe (`PileSwipe.keep`). |
| Reduce motion | no flight: the desk cover fades out where it was over `standard`, then the toast appears. The tab does not pulse and the landing ring does not show. |

In code: `showFinishSheet` and `FinishSheet` (`lib/features/book_detail/widgets/finish_sheet.dart`), `ShelfFlight`, `ShelfFlightLayer`, `ShelfView`, `ShelfRowView` (`lib/features/shelf/`), `AppMotion.finishSheetDelay` and `AppMotion.shelf*`.

### 23. Go to a book you already have

Add book finds the book in a pile and the user taps "Go to it" (YEY-86). Design canvas frame: Duplicates.

| Property | Value |
| -- | -- |
| Sheet | the duplicate sheet and Add book close with the standard sheet motion (moment 7). |
| Page | another pile's page turns first, like a tap on its tab. A zoomed pile goes back to 1×. |
| Scroll | the book moves to the focus line over `landingCamera` on `landingCameraCurve`, so the focus label shows how long it has waited. A book on the floor beside the pile scrolls the pile to the floor; a smashed pile moves its camera to fit every book. |
| Ring | then a `size/found-ring` ring in `color/accent/pickle` pulses around the spine for `foundRing` = 1.2 s: `foundRingPulses` = 1.5 cosine waves, so it glows twice and ends invisible. Its bottom edge lies on the spine, because the next spine covers anything below. |
| On the desk | nothing scrolls: the book's detail opens from its desk cover. |
| Reduce motion | the pile jumps to the book and the ring shows for the same 1.2 s without pulsing. |

In code: `PilesCubit.seek`, `PileCubit.seek`, `PileView`, `ScatterView`, `FoundRing` (`lib/features/pile/widgets/found_ring.dart`), `AppMotion.foundRing*`.

### 24. Explore: swiping book cards

Cards of suggested books, opened from a wish pile (YEY-87). Design canvas frame: Explore.

| Property | Value |
| -- | -- |
| Drag | the card follows one finger in any direction and tilts with its sideways offset, up to `exploreTiltDegrees` = 12° at `exploreTiltReach` = 50 % of the card width. |
| Next card | waits underneath at `explorePeek` = 94 % and grows to full size as the drag nears the turning point. |
| Stamp | from `exploreTurn` = 35 % of the card width the stamp shows: Want it (right, `color/accent/pickle`), Skip (left, `color/state/danger`), Have it (up, `color/text/primary`, with the pile it goes to). Light haptic each time one appears. |
| Release | past the turning point, or a fling of `exploreFling` = 800 px/s the way the card already moved, the card leaves. Flinging a far card back keeps it. Anything else springs home on `springSoft`. |
| Leaving | the card flies `exploreFlightReach` = 1.6 card lengths out over `exploreFlight` (`standard`) on `exploreFlightCurve` (`enterCurve`) with its stamp on. Medium haptic. The buttons, the details sheet and the screen reader actions fly the card the same way. The next card can be dragged at once. |
| Undo | the card flies back in from the side it left on `springSoft`, without a haptic. Cancelling the duplicate sheet returns the card the same way. |
| Toast | says what happened, with Undo, for `exploreToast` = 4 s (it stays with a screen reader on); the undo button in the header stays. |
| Landing | on leaving Explore, however it is left, the last book swiped right drops onto the wish pile (moment 5). |
| Reduce motion | no tilt and no growing; the card fades out where it is over `exploreReduced` (`standard`) and fades in on undo. Stamps still show. |

In code: `ExploreStack` (`lib/features/explore/widgets/explore_stack.dart`), `SwipeIntent` (`lib/features/explore/swipe_intent.dart`), `AppMotion.explore*`.

### 25. Moving in: the pile goes up to the cloud

The first upload after signing in (YEY-42). No design canvas frame yet.

| Property | Value |
| -- | -- |
| Sheet | a glass sheet rises with the standard sheet motion (moment 7) once the pile page is on top. When the account already has books it opens with the merge question, and Merge turns the same sheet into the progress sheet. |
| Picture | up to five of the person's own spines lie under a `color/accent/pickle` cloud, each `moveInRestOffset` = 8 px off centre at most, seeded by book id. |
| Progress | the picture and the bar follow the rows sent. A jump plays over `moveIn` = 1.6 s, so an upload that is one request still shows the whole flight. |
| Flight | the books leave from the top. Each takes `moveInBookSpan` = 45 % of the progress, with starts spread evenly: up to the cloud on `moveInCurve` (`standardCurve`), scaling 1 → `moveInScale` = 0.2, leaning up to `moveInTiltDegrees` = 10° on the way and fading out from `moveInFadeFrom` = 70 % of its flight. |
| Done | the cloud gets a check mark and glides to the middle of the picture over `emphasized` on `emphasizedCurve`, the text changes, and the sheet's height follows over `standard`. The sheet stays until it is closed. |
| Offline or failed | the books stop where they are and the text says it carries on by itself. |
| Reduce motion | no flight and no played jump: the books fade out where they lie as the bar fills, and the cloud and the sheet jump to their last place. |

In code: `MoveInGate`, `MoveInSheet`, `MoveInStage` (`lib/features/account/`), `AppMotion.moveIn*`.

### 26. Gold foil: the light moves when the spine moves

A spine with the gold foil finish (YEY-46) catches the light. Nothing plays by itself: the shine is a function of where the spine is on the screen, so it moves exactly when the spine does. No design canvas frame yet.

| Property | Value |
| -- | -- |
| Shine | the bright line sits at `0.5 + foilShineReach × sin(2π × turns)` across the band, with `foilShineReach` = 0.75, so it runs off both ends |
| Turns | the spine's centre, `(x + y) / foilShineTravel` (420 px a turn), plus its lean on the screen, `angle / 2π × foilShineLean` (12 turns in a full circle, a whole number so a tumbling book never jumps), plus the pile's turn × `foilShineTurn` (1.6) |
| What moves it | scrolling, the sway, tilting the phone, a two-finger turn, dragging a spine, falling in Smash |
| Finish sheet | each finish picked starts tilted by `finishTiltDegrees` = 6° and settles over `slow` on `enterCurve`, so the gold catches the light once; no tilt under reduce motion |
| Reduce motion, far away | the shine stays at its resting place, `foilRestingShine`; so it does on a spine drawn without detail when the pile is zoomed far out |
| Cost | only foil spines follow their position, after each frame that is drawn anyway; so a pile at rest is not redrawn. The shine is one frame behind the spine |

In code: `SpineShine`, `SpineFinishPainter`, `AppMotion.foilShine*`, `AppMotion.finishTiltDegrees`.

### 27. Reading goal: the ring and the chart

The ring beside the pile's height and the chart on its sheet (YEY-47). No design canvas frame yet.

| Property | Value |
| -- | -- |
| Ring | the arc rolls to its new share over `goalRing` (`counterRoll`, the same as the height counter) on `standard`, so the number and the ring move together when a book leaves the pile |
| Zoomed out | the ring fades with the desk and the buttons; only the counter grows |
| Chart | the line and its fill are drawn from left to right over `goalChart` (`slow`) on `goalChartCurve` (`emphasizedCurve`); then the dot of today appears |
| Finger on the chart | a tap or a sideways drag picks the nearest week: a hairline and the dot jump to it, and the text above says the week and the amount. No easing, so it keeps up with the finger |
| Reduce motion | the ring and the chart show their last state at once |

In code: `GoalRing`, `GoalChart` (`lib/features/reading_goal/widgets/`), `AppMotion.goalRing`, `AppMotion.goalChart*`.

## Checking motion in code

- Every token is a `static const` on `AppMotion`, and so are the per-moment numbers above (max rotation, lag, stagger, thresholds), named after the moment, for example `AppMotion.wobbleMaxRotation`.
- Spring moments are tested by pumping frames and checking the end state, not intermediate frames.
- Reduce motion is tested by wrapping the widget in `MediaQuery(data: MediaQueryData(disableAnimations: true))`.
