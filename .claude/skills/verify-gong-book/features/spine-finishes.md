# Spine finishes

Cloth, leather, gold foil and hardcover spines (YEY-46). Anyone can preview them; saving needs Lifetime.

## Sub-features

- `book`: Book detail › `SIZE AND SPINE` ends with a `Spine finish` row, on every book except a wish and a book with a spine photo. `Same as pile` follows the pile.
- `pile`: a long press on a pile's chip › `Spine finish`, bought piles only. It dresses every book without a finish of its own.
- `paywall`: a free user's button reads `Use this finish with Lifetime`. Back returns to the open sheet.
- `locked`: without Lifetime every spine is plain; the rows keep `spine_finish`.
- `shine`: the gold bands change as the pile scrolls, sways, or lies scattered after Smash.

## Driving it with drive.sh

Launch with `DEFINES=<file>`, a JSON file holding `{"DEV_ENTITLEMENT": "free"}`. `Lifetime (debug)` at the end of Settings switches it for the run; every start is free again, which is a quick way to see `locked`.

- **Pile.** `adb shell input swipe 97 173 97 173 700` presses the first chip. Then `$D tap 'Spine finish'`, `$D tap '^Leather'`, `$D tap 'Use this finish'`.
- **Book.** `$D tap 'Piranesi, '`, swipe up once, `$D tap 'Spine finish'`. Tap a spine only while the pile is at the top: a spine scrolled behind the action bar hands the tap to `Shuffle`.
- **Proof.** `$D db "select name, spine_finish, unsent from piles"` and `$D db "select title, spine_finish, unsent from books where spine_finish is not null"`. The names are `plain`, `cloth`, `leather`, `foil`, `hardcover`.
- **Mid-drag.** `long-drag` cannot stop halfway. Use `input motionevent DOWN`, a pause of 0.8 s, `MOVE`, then `screencap` before `UP`.
