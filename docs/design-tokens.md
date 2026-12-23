# Design tokens

The visual language of Gong Book: a warm paper desk, ink type, one tangerine accent, and covers that bring their own color. The [Gong Book Design System](https://claude.ai/artifact/QtWim6LT7nduyD2V4Xt8G1) and `lib/core/design_system/` use the same token names.

This file is the source of truth for values in code. The Design System is where people look at and edit the tokens; a change there reaches this file and the code through a sync ticket.

## Moodboard

What each reference teaches. The image shots are on the `Moodboard` frame of the Figma archive.

| Slot | Reference | What it teaches |
| -- | -- | -- |
| Motion | Wonderous by gskinner (Flutter showcase) | Flutter can carry editorial, physical motion; heroes should feel like objects moving, not screens swapping. |
| Glass | iOS 26 Liquid Glass | Glass is for things floating *over* content (labels, sheets, chips), never for the content itself. Legibility comes from tint and edge, not from blur alone. |
| Physics | A real tsundoku stack photographed from the side | Imperfection is the charm: small stable offsets and tilts, thick and thin books mixed, nothing perfectly aligned. |
| Spine / book | Bookshop shelves seen from across the room | Spines read as color rhythm before they read as titles. That's why a drawn spine has no title; only a photo of the real spine shows one. |
| Typography | Fraunces specimen (Undercase Type) | A soft, slightly wonky serif makes numbers feel warm ("214 days") without looking like a finance app. |
| Color | Kinfolk / Monocle print layouts | Off-white paper, near-black ink, a single accent. The covers supply all the other color. |
| Hero transition | Apple Books opening a cover | The cover *is* the detail page's anchor; the background takes its tint from the cover. |
| Wrapped / stories | Spotify Wrapped | One big number per slide, playful copy, tap to advance. |

## Color

Semantic tokens alias primitives. In code, light and dark are two instances of the same `ThemeExtension` (`AppColors.light` and `AppColors.dark`).

### Primitives

| Token | Value |
| -- | -- |
| `paper/50` | `#FBF8F3` |
| `paper/100` | `#F3EDE3` |
| `paper/200` | `#E6DCCB` |
| `ink/900` | `#1C1A17` |
| `ink/700` | `#3A3631` |
| `ink/500` | `#6E675D` |
| `ink/300` | `#A39B8F` |
| `night/950` | `#0F0E0C` |
| `night/900` | `#1A1815` |
| `night/800` | `#26231F` |
| `tangerine/500` | `#E0703A` |
| `tangerine/300` | `#F2A57E` |
| `pickle/500` | `#8BA35A` |
| `pickle/300` | `#B9CC8C` |
| `brick/500` | `#B23A2A` |
| `brick/300` | `#EF8A74` |
| `glass/light` | `#FFFFFF` at 55 % |
| `glass/dark` | `#26231F` at 55 % |
| `glass-edge/light` | `#FFFFFF` at 70 % |
| `glass-edge/dark` | `#FFFFFF` at 12 % |
| `glass-solid/light` | `#FBF8F3` at 92 % |
| `glass-solid/dark` | `#26231F` at 92 % |
| `scrim/light` | `#1C1A17` at 40 % |
| `scrim/dark` | `#0F0E0C` at 60 % |
| `paper/aged` | `#E2CC98` |
| `dust/light` | `#6E675D` at 45 % |
| `dust/dark` | `#E6DCCB` at 30 % |
| `ink/200` | `#B8B0A4` |
| `dusk/950`, `dusk/900`, `dusk/800` | `#161827`, `#1F2236`, `#2C3048` |
| `rain/950`, `rain/900`, `rain/800` | `#11171C`, `#1A2229`, `#27313A` |
| `lamp/950`, `lamp/900`, `lamp/800` | `#1B130E`, `#261B14`, `#36281D` |
| `berry/950`, `berry/900`, `berry/800` | `#5A0A12`, `#3A0D13`, `#4E1A20` |
| `wine` | `#2A0A0E` |
| `wine/700` | `#7A0C1A` |
| `blush/200`, `blush/400` | `#F7E0DA`, `#CC958C` |
| `frost-edge` | `#FFEBE1` at 16 % |
| `cover-edge/light` (**new**) | `#1C1A17` at 24 % |
| `cover-edge/dark` (**new**) | none (0 %) |

### Semantic

| Token | Light | Dark | Use |
| -- | -- | -- | -- |
| `color/bg/canvas` | `paper/50` | `night/950` | screen background |
| `color/bg/surface` | `paper/100` | `night/900` | cards, desk, inputs |
| `color/bg/glass` | `glass/light` | `glass/dark` | glass tint over a blur |
| `color/bg/glass-solid` | `glass-solid/light` | `glass-solid/dark` | glass without blur (fallback) |
| `color/bg/scrim` | `scrim/light` | `scrim/dark` | behind sheets and dialogs |
| `color/border/subtle` | `paper/200` | `night/800` | dividers, empty desk slot (dashed) |
| `color/border/glass` | `glass-edge/light` | `glass-edge/dark` | 1 px edge on glass |
| `color/border/cover` (**new**) | `cover-edge/light` | `cover-edge/dark` | `size/hairline` just inside every cover, and around near-white and photographed spines (YEY-57). Every dark theme has none |
| `color/text/primary` | `ink/900` | `paper/50` | titles, body |
| `color/text/secondary` | `ink/500` | `ink/300` | metadata, captions |
| `color/text/tertiary` | `ink/300` | `ink/500` | disabled and placeholder only |
| `color/text/on-accent` | `ink/900` | `ink/900` | text and icons on an accent fill |
| `color/accent/primary` | `tangerine/500` | `tangerine/300` | primary button, add button, desk hover |
| `color/accent/pickle` | `pickle/500` | `pickle/300` | "finished" and success moments |
| `color/state/danger` | `brick/500` | `brick/300` | errors, destructive actions |

### Brand

The brand color (CI) of the logo, the app icon and the splash. Both tokens are the same in light and dark.

| Token | Light | Dark | Use |
| -- | -- | -- | -- |
| `color/brand/ci` | `tangerine/500` | `tangerine/500` | brand fill: app icon, splash background, logo plate |
| `color/brand/on-ci` | `paper/50` | `paper/50` | the logo mark on `color/brand/ci` |

Logo and graphics only. `brand/on-ci` on `brand/ci` is about 3:1, enough for a large mark but not for text, so never put small text on the brand color. Buttons and UI accents use `color/accent/primary`.

#### App icon

The icon is the logo mark, the same symbol as the native splash. `make icons` draws every image below with `BrandMarkPainter` (`tool/render_brand_images.dart`) into `assets/icon/`, next to an SVG of each, then generates the platform icons from `flutter_launcher_icons.yaml`.

| Image | Canvas | Mark | Fill |
| -- | -- | -- | -- |
| iOS | 1024, full bleed `color/brand/ci`, no alpha | 80 % of the canvas, centred (the 120 viewBox at `translate(12, 12) scale(0.8)`) | `color/brand/on-ci` |
| iOS dark (18+) | 1024, transparent: iOS draws its dark backdrop | as iOS | `color/brand/ci` |
| iOS tinted (18+) | 1024, transparent | as iOS | white: iOS tints by luminance |
| Android foreground | 108 dp, transparent | 73 dp, centred (`translate(17.5, 17.5) scale(0.6083)`), every point within 32.3 dp of the centre, inside the 33 dp safe circle | `color/brand/on-ci` |
| Android background | 108 dp | | `color/brand/ci` |
| Android monochrome (13+) | as the foreground | as the foreground | black: Android themes it |

Android before 8 uses the iOS image. `flutter_launcher_icons` 0.14 rewrites `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS` in the Xcode project to `AppIcon`; `make icons` sets it back to `YES`.

### Contrast (WCAG 2.1)

| Pair | Light | Dark |
| -- | -- | -- |
| text/primary on bg/canvas | 16.4 | 18.2 |
| text/secondary on bg/canvas | 5.3 | 7.0 |
| text/secondary on bg/surface | 4.8 | 6.5 |
| text/on-accent on accent/primary | 5.4 | 8.7 |
| state/danger on bg/canvas | 5.6 | 7.9 |
| text/tertiary on bg/canvas | 2.6 | 3.5 |
| brand/on-ci on brand/ci (graphics) | 3.0 | 3.0 |

`text/tertiary` fails AA on purpose: use it only for disabled text and placeholders, never for information. White on `tangerine/500` is only 3.0, which is why `text/on-accent` is ink in both modes.

### Spine colors

Spine colors come from the book cover's dominant color, not from tokens. The Apple and Google sign-in buttons are the other exception: they follow each company's brand rules. Books without a cover use a stable color picked by book id from the cover-less palette: `#3F4A6B`, `#7FB39A`, `#C0623E`, `#8E5A7A`, `#D6A93F`, `#4E6E58`.

The parts of a spine that are not the cover do come from tokens:

| Token | Light | Dark | Use |
| -- | -- | -- | -- |
| `color/spine/page-block` | `paper/100` | `paper/100` | page block on the right end; also what an aged cover fades toward |
| `color/spine/page-aged` | `paper/aged` | `paper/aged` | page block of a fully aged book |
| `color/spine/dust` | `dust/light` | `dust/dark` | dust specks and film on an aged spine |

### Shelf

The finished shelf (YEY-85, Design canvas frame "Shelf · finished books by year") stands books on wooden planks, one per year. The wood is a graphic, never a ground for text: year labels and counts sit on `bg/canvas` above each plank.

| Token | Light | Dark | Use |
| -- | -- | -- | -- |
| `color/shelf/wood-top` | `#C99A6B` | same | the plank's top face, a gradient from top… |
| `color/shelf/wood-mid` | `#B7865A` | same | …through this stop at 55 %… |
| `color/shelf/wood-bottom` | `#9C6F45` | same | …to this one at the bottom. The face is `size/shelf-plank` = 12 px tall |
| `color/shelf/wood-edge` | `#8A5F3A` | same | the plank's front edge, `size/shelf-plank-edge` = 6 px tall, under the top face |

The plank casts `elevation/mid`. The DNF tag (พักไว้ก่อน) is a glass chip with `text/primary`.

Books on the shelf are the pile's spines (`SpineMetrics`) stood upright and drawn at `size/shelf-spine-scale` = 0.56 of their pile size, so an A5 book (242 px long) stands about 135 px tall and thickness keeps the same proportion. They stand `size/shelf-spine-gap` = 3 px apart, with a clean cover and no aging: they have been read. A DNF book lies flat at the row's end at the same scale.

### Themes

A theme is a palette plus a background behind the pile (`AppTheme`, YEY-34). **Paper** is the look above and follows the phone's light or dark mode. The other themes are always dark. Their palette is `color/*` dark with these changes:

| Theme | `bg/canvas` | `bg/surface` | `border/subtle` | `bg/glass`, `bg/glass-solid` | `text/secondary` |
| -- | -- | -- | -- | -- | -- |
| Dusk | `dusk/950` | `dusk/900` | `dusk/800` | `dusk/900` at 55 %, 92 % | `ink/200` |
| Rain | `rain/950` | `rain/900` | `rain/800` | `rain/900` at 55 %, 92 % | `ink/200` |
| Cozy Library | `lamp/950` | `lamp/900` | `lamp/800` | `lamp/900` at 55 %, 92 % | `ink/200` |
| Christmas | `berry/950` | `berry/900` | `berry/800` | `wine` at 72 %, `berry/900` at 92 % | `blush/200` |

Christmas also changes `text/tertiary` to `blush/400`, `border/glass` to `frost-edge`, `accent/primary` to `paper/50` and `text/on-accent` to `wine/700` (YEY-78): tangerine on red is only 1.8–2.9:1, so the main button turns cream with wine-red text (10.5:1). `blush/200` is a shade lighter than the canvas frame's `#F3D5CE`: secondary text lies straight on the brightest red of the sky in the empty pile, where `#F3D5CE` is 4.3:1 and `#F7E0DA` is 4.7:1.

The palettes are placeholders until the themes are designed in the Design System. Christmas follows the Design canvas frame "Theme · Christmas v2" (YEY-78).

Background colors:

| Theme | Background | Colors |
| -- | -- | -- |
| Paper | flat `bg/canvas` | none |
| Dusk | three soft glows drifting over `bg/canvas` (fragment shader `shaders/dusk.frag`) | rose `#C96A7A`, amber `#E0A35A`, teal `#3E7F8C`, each at 20–25 % |
| Rain | 90 streaks falling down a window, `bg/canvas` to `#1B262E` from top to bottom | streaks `#CFE0EA` at 6–20 % |
| Cozy Library | a lamp glow from the top left and 40 dust motes rising | glow `#F2B66B` at 22 %, motes `#F6D9A8` at 15–45 % |
| Christmas | a red sky (radial, centre at 50 % across and 78 % down, 120 % wide and 75 % tall), 9 bokeh glows, 110 snowflakes in three sizes (radius 1.5, 2.4 and 3–4 with a soft halo), two big six-armed snowflakes in a snowbank whose ridge meets the pile floor (the floor line sits 14 px below the bank's top; 116 px tall where no floor is given, as in previews), and a string of 15 bulbs in three swags hung 4 px below the top safe area. Sizes are for a 390 px wide screen and scale with width. Snow and lights never enter the top safe area. | sky `#C8102E`, `#A00E24`, `#8E0E1F` to `bg/canvas`; bokeh `#FFD7A8`, `#F7A6A0` at 11–20 %; snow `#FFFFFF`, shade `#DCE4EE`, snowbank `#F7F9FC`; wire `#2B1A12`; bulbs `#FFD36E`, `#FFF4D6`, `#7BD389`, `#9AD8FF`, twinkling over 2.4 s out of step |

Christmas also dresses the pile page (YEY-78, motion in `docs/motion-spec.md` moment 16). Sizes are in logical px.

| Piece | Look | Colors |
| -- | -- | -- |
| Snow cap | bumps every 14 px along the desk card's top edge (inset by half `radius/lg`) and along the top book (inset 6 % each end), up to 8 px tall, with a shade line | snow `#FFFFFF`, shade `#DCE4EE` |
| Garland | one curve per book, from 22 % down at one end to 80 % down at the other, alternating sides so the pile zigzags; stroke 1.4 px, one bulb every 44 px (radius 3, glow 7) | wire `#173A26`, bulbs as the lights at the top |
| Baubles | 0–2 per book, seeded by book id, hanging between the bulbs; radius 5.5 px on a 2 px drop | red `#D7263D`, gold `#F2C14E`, cap `#B8860B` |
| Star | on the top book, sitting on its snow cap; radius 17 px with a glow at 28 % | gold `#F2C14E`, edge `#B8860B`, glow `#FFD36E` |
| Gifts | two or three on the floor line beside the bottom book, the biggest 44 px; left out when books lie on the floor or there is no room | box `#FBF8F3`, lid edge `#E3DACB`, ribbon `#C8102E` |
| Empty pile | a 220 × 96 px snow mound with two gifts and the star lying at −24° | snowbank `#F7F9FC` |
| Santa | 84 × 68 px: head, hat and mittens above the desk card's top edge, his body hidden behind it. His left edge sits 136/358 of the card's width in from its right edge (136 px on the canvas frame's 358 px card), so on a narrow phone he moves right, clear of the pile height above the desk. He never sits closer than 122 px (the 44 px goal ring and his hat's 78 px), so his hat stays off the ring at 320 and 360 px (YEY-47). He has a 44 × 44 px tap target on his head. Our own drawing. | suit `#D7263D`, skin `#F4C7A1`, cheeks `#F2A57E`, nose `#E58E73`, beard `#FFFFFF` / `#F1F1F1`, mittens `#1F5E3B` |

`text/primary` and `text/secondary` on `bg/glass` pass 4.5:1 over every background tone. Tones are the large areas a line of text can sit on: glows count, single particles do not. `test/core/design_system/app_theme_test.dart` checks this.

#### My theme

A person with Lifetime can make one theme of their own (YEY-45, `CustomTheme`), in one of two ways.

**Mix.** Any background with the palette of any theme above, Christmas included. The backgrounds are still (Paper), aurora (Dusk), rain, dust (Cozy Library) and snow: the 110 Christmas flakes over a flat `bg/canvas`, with none of the Christmas decorations. The Paper palette keeps following the phone's light or dark mode. On a light canvas the backgrounds draw with other colors, because white rain, dust and snow would not show and dark glows would not leave room for text:

| Background | On a light `bg/canvas` |
| -- | -- |
| Aurora | the same three hues at 88 % lightness (HSL) and 60 % opacity |
| Rain | `bg/canvas` to `border/subtle`, streaks in `text/secondary` at 11–36 % |
| Dust | motes in `accent/primary` |
| Snow | flakes in `border/subtle`, 30 % of the way to `text/tertiary` |

**Photo.** The photo is shrunk to 480 px on its longest side, blurred (sigma 10) and saved like that; the original is not kept. Its main color comes from the same code as spine colors (`dominantColor`) and gives an always-dark palette, in HSL with the photo's hue:

| Token | Saturation | Lightness |
| -- | -- | -- |
| `bg/canvas`, `bg/surface`, `border/subtle` | the photo's, kept in 15–45 % | 7 %, 12 %, 19 % |
| `accent/primary` | the photo's, kept in 55–80 % | 74 % |

The slider turns the accent's hue by up to 90° either way. A photo whose main color is almost grey (channels less than 8 % apart) uses `night/950`, `night/900` and `night/800` with the accent `tangerine/300`: grey has no hue, and would come out red. The other tokens follow the dark themes above.

**Contrast.** `ReadableBackground` lays a veil of `bg/canvas` over a made background, in steps of 5 %, until `text/primary` and `text/secondary` reach 4.5:1 (plus 0.05 to spare, for rounding) on every tone: straight on the background, on `bg/glass` and on `bg/glass-solid`. So a dark palette darkens the background and a light one lightens it. A mix never needs more than half (`test/core/design_system/themes/readable_background_test.dart`). A photo always gets at least 30 %; its tones are the lightest pixels of the blurred picture. The built-in themes have no veil.

### Wrapped

Each Wrapped slide sits on one ground with an ink colour:

| Slide | Ground | Ink |
| -- | -- | -- |
| Still in the pile, Top author | `color/accent/primary` | `color/text/on-accent` |
| Money in the pile, Pile height | `color/accent/pickle` | `color/text/on-accent` |
| Priciest, Longest in the pile, Finished vs added | `color/bg/canvas` | `color/text/primary` |
| Longest read, Gave up, empty year | `color/bg/surface` | `color/text/primary` |

- A wash of up to 4 soft circles in the year's cover colours lies over the ground, as radial gradients that fade to clear: `opacity/wrapped-wash` = 0.75 in light, 0.45 in dark.
- Progress tracks and the comparison bars use the ink at `opacity/wrapped-track` = 0.25.
- Glass on a slide is tinted with its ground.

## Typography

Fraunces for display, numbers and book titles. Anuphan for UI text, Thai and Latin. Fraunces has no Thai glyphs, so every Fraunces style falls back to Anuphan for Thai characters (`fontFamilyFallback: ['Anuphan']`), which keeps mixed titles like "ฆาตกรรมกลางกรุง · The Midnight Library" on one baseline.

| Style | Font | Size | Line height | Letter spacing |
| -- | -- | -- | -- | -- |
| `Display/Hero number` | Fraunces Bold | 64 | 100 % | 0 |
| `Display/Title` | Fraunces SemiBold | 32 | 110 % | 0 |
| `Heading/Book title` | Fraunces SemiBold | 22 | 125 % | 0 |
| `Body/Regular` | Anuphan Regular | 16 | 150 % | 0 |
| `Body/Secondary` | Anuphan Regular | 14 | 145 % | 0 |
| `Label/Medium` | Anuphan Medium | 13 | 130 % | 0 |
| `Label/Caps` | Anuphan SemiBold | 11 | 130 % | 8 % |
| `type/display/story` | Fraunces Bold (opsz 96) | 96 | 95 % (110 % in Thai) | −2 % (0 in Thai) |

Thai rules:

- Any style that can show Thai keeps a line height of at least 125 %, so stacked vowels and tone marks are not clipped. `Display/*` styles only show numbers and short Latin titles.
- `Label/Caps` uppercases and letter-spaces Latin only. In Thai it uses the same size with no letter spacing.
- Book titles wrap to at most 2 lines and end with an ellipsis. Thai titles break with the platform line breaker, never by character.
- `type/display/story` is the one big number on a Wrapped slide. In Thai it opens up to 110 % and drops the negative letter spacing, so stacked marks are not clipped.

## Spacing

| Token | Value |
| -- | -- |
| `spacing/xs` | 4 |
| `spacing/sm` | 8 |
| `spacing/md` | 12 |
| `spacing/lg` | 16 |
| `spacing/xl` | 24 |
| `spacing/2xl` | 32 |
| `spacing/3xl` | 48 |

Screen side margin is `spacing/xl`.

## Sizes

Fixed component sizes. They live on `AppSizes` and do not change with theme or text scale.

| Token | Value | Use |
| -- | -- | -- |
| `size/cover-sm` | 40 | cover in a search result row (2:3, so 60 tall) |
| `size/cover-md` | 72 | cover on the confirm step and the manual cover picker |
| `size/spinner-inline` | 20, stroke 2 | progress inside a button |
| `size/camera-preview` | 280 tall | ISBN scanner preview, full sheet width |
| `size/sheet-height` | 92 % of the screen | add book sheet |
| `size/cover-desk` | 56 | cover in a desk slot (2:3, so 84 tall) |
| `size/dash` | 6 long, 4 gap | dashed outline of an empty desk slot |
| `size/hairline` | 1 | dashed outlines, the floor line under the pile, the edge of covers and pale spines |
| `size/cover-detail` | 200 | cover on the book detail page (2:3, so 300 tall) |
| `size/drop-target-border` | 2 | desk border while a dragged spine hovers over it |
| `size/focus-label-max-width` | 220 | widest the focus line label gets; the title wraps to 2 lines, then ellipsis |
| `size/pile-action-min-width` | 72 | narrowest a pile action button gets; below 4 of these the bar folds into one "Arrange" menu button |
| `size/pile-action-bar-height` | 56 | the glass pile action bar; the pile starts this much (plus `spacing/sm`) lower |
| `size/add-button-height` | 40 | the visible add button (Material 3 filled button); the pile floor sits `spacing/lg` above its top edge |
| `size/scatter-page-width` × `size/scatter-page-height` | 10 × 13 | a page fluttering out of a landing book after Smash (motion-spec moment 8) |
| `size/splash-mark` | 216 | the logo mark on the splash, centred on the whole screen (not the safe area). The native splash uses the same size: 216 pt on iOS, 216 dp on Android, and a 288 dp Android 12 icon with the mark in its 192 dp circle |
| `size/gong-ring-stroke` | 2 | stroke of the rings around the cover when the gong rings |
| `size/glass-icon-button` | 44 | round glass icon button, such as Settings in the pile header |
| `size/theme-preview` | 88 × 120 | a theme tile in the Settings theme picker |
| `size/theme-swatch` | 64 × 64 | a background or palette tile in the theme editor. Small enough that the fifth tile shows its edge on a 360–412 px wide phone |
| `size/selected-ring` | 2 | ring around the chosen theme tile |
| `size/found-ring` | 3 | the `color/accent/pickle` ring around a spine that "Go to it" just found (motion-spec moment 23) |
| `size/duplicate-cover` | 56 | cover on the "you already have this" sheet |
| `size/pile-tab-max-width` | 150 | widest a pile tab gets in the header; a longer name ends in an ellipsis |
| `size/pile-kind-mark` | 6 | the dot before a pile name: filled for a bought (dong) pile, a ring for a wanted (wish) pile |
| `size/monthly-bar` | 12 tall | the pile-height bar on the monthly summary sheet, full width, `radius/full` |
| `size/store-mark` | 40 × 40 | the round tile with a store's initial in the Buy online list, `color/bg/surface` with a `color/border/subtle` hairline |
| `size/wrapped-progress` | 3 tall | a story progress bar on Wrapped, `radius/full`, track in the ink at `opacity/wrapped-track` |
| `size/wrapped-share-button` | 52 tall | the glass Share pill at the bottom of a Wrapped slide, full width minus `spacing/lg` each side |
| `size/wrapped-share` | 360 × 640, captured at 3× | a Wrapped share image: 1080 × 1920 PNG, no status bar or chrome, "Gong Book · Wrapped <year>" at the bottom |
| `size/wrapped-cover` | 150 (2:3, so 225 tall) | the cover on the priciest-book slide |
| `size/wrapped-spine-length` | 200 | longest spine in the oldest-books pile on the first Wrapped slide; 200 px = 300 mm, so the spines keep their true proportions |
| `size/wrapped-height-chart` | 250 tall | the pile height chart on the Wrapped height slide |
| `size/shelf-plank` | 12 tall | the top face of a shelf plank (Color › Shelf) |
| `size/shelf-plank-edge` | 6 tall | the front edge under the plank's top face |
| `size/shelf-spine-scale` | 0.56 | a shelf spine's size against its pile size |
| `size/shelf-spine-gap` | 3 | the gap between books standing on a shelf; `spacing/md` before the first resting DNF book |
| `size/explore-pill-max-width` | 170 | widest the "Find new books" pill gets beside the wish pile's count; a longer label ends in an ellipsis |
| `size/explore-skip-button`, `size/explore-have-button`, `size/explore-want-button` | 60, 56, 66 | the round Skip, Have it and Want it buttons under the Explore cards; Want it is filled with `color/accent/primary` |
| `size/explore-card-max` | 360 × 560 | largest an Explore card gets in portrait; it fills the space on a smaller phone. In landscape only the height is capped. |
| `size/explore-cover-max` | 220 (2:3, so 330 tall) | the cover on an Explore card |
| `size/explore-detail-cover` | 96 | the cover on the Explore details sheet |
| `size/explore-stamp-border` | 3 | the border of the Want it, Skip and Have it stamps |
| `size/explore-reason-icon` | 16 | the icon before the reason on an Explore card |
| `size/spine-guide-height` | 544 (112 wide, the same 112:544 on shorter screens) | the frame in the spine camera |
| `size/spine-shutter` | 76 | the shutter button |
| `size/spine-result` | 120 × 440 | largest the cropped spine is shown |
| `size/spine-corner-dot` | 20 | the visible dot of a corner handle; its touch area is `size/glass-icon-button` |
| `size/spine-thumb` | 28 × 96 | the spine preview in Add book |
| `size/spine-detail-height` | 150 | the spine in the size card on Book detail |
| `size/finish-preview-height` | 120 | the spine or small pile previewed at the top of the finish sheet |
| `size/finish-tile-height`, `size/finish-tile-spine` | 56, 24 | a tile in the finish sheet, and the spine drawn in it |
| `size/size-chip-height` | 44 | the pocket, A5, B5 and large chips |
| `size/move-in-stage` | 200 | height of the picture on the move-in sheet: the cloud above the pile |
| `size/move-in-cloud` | 72 | the cloud icon |
| `size/move-in-spine` | 150 | the longest spine in that pile |
| `size/goal-ring`, `size/goal-ring-stroke`, `size/goal-ring-icon` | 30, 3, 16 | the reading goal ring in the pile header, inside a `size/glass-icon-button`. The track is a `size/hairline` circle in `color/text/tertiary`; the progress is `color/text/primary`, and `color/accent/pickle` with a check mark once the goal is reached |
| `size/goal-chart` | 200 tall | the pile chart on the reading goal sheet, dates included |
| `size/goal-chart-line`, `size/goal-chart-target`, `size/goal-chart-dot` | 2, 1.5, radius 5 | the pile line (`color/text/primary`), the dashed goal line (`color/text/secondary`, `dashLength` on and `dashGap` off) and the chosen point (`color/accent/primary` with a 2 px ring in `color/bg/canvas`). Under the line lies `color/accent/primary` at `opacity/goal-chart-fill` = 12 % |
| `size/widget-pile`, `size/widget-pile-density` | 160, 3 | the square picture of the pile on the medium home screen widget, and its pixels per point. The background is transparent, so one picture serves light and dark |
| `size/widget-pile-headroom`, `size/widget-pile-min-scale` | 4, 0.2 | the space above the top book, and the smallest a spine is drawn there (1 = a phone's pile). A pile that is still too tall keeps its newest books and runs off the bottom edge |
| `size/sign-in-button-height`, `size/sign-in-button-max-height` | 48, 60 | the Apple and Google buttons on the sign-in sheet, always the same height as each other; they grow with the text size up to 60 |
| `size/google-mark` | 20 | the Google "G" on its button |

### Home screen widgets

The system draws the widgets (YEY-48), so they can't use Fraunces, Anuphan or the theme. Their few values live in `ios/PileWidget/PileWidget.swift` and `android/app/src/main/res`; change them together.

| Part | Value |
| --- | --- |
| Background, text, second line | `color/bg/canvas`, `color/text/primary`, `color/text/secondary` of the Paper theme, light and dark with the phone |
| Font | the system serif for titles and numbers, the system font for the count |
| Small widget | the book's spine color, with the title and days in `ink/900` or `paper/50`, whichever reads. A color neither reads on is darkened until `paper/50` passes 4.5:1. A hinge line 8 wide, 8 from the left, black at 12 % |
| Medium widget | the pile stands on the bottom edge at the right; height above count at the left |
| Corners | the system's; 16 on Android 11 and older |

## Radii

| Token | Value | Use |
| -- | -- | -- |
| `radius/xs` | 4 | spine ends |
| `radius/sm` | 8 | chips, small covers, desk cards |
| `radius/md` | 16 | glass label, inputs, detail cover |
| `radius/lg` | 24 | desk, cards |
| `radius/xl` | 32 | sheets (top corners) |
| `radius/full` | 999 | pills, add button |

## Elevation

Shadows are warm ink, never pure black on light. In dark mode shadows barely show, so glass edges do the separating.

| Token | Light | Dark | Use |
| -- | -- | -- | -- |
| `elevation/low` | y 1, blur 2, `ink/900` 8 % | y 1, blur 2, black 30 % | resting cards, glass fallback, spines in the pile |
| `elevation/mid` | y 4, blur 12, `ink/900` 12 % | y 4, blur 12, black 40 % | desk, height chip, add button |
| `elevation/high` | y 12, blur 32, `ink/900` 18 % | y 12, blur 32, black 50 % | lifted spine while dragging (`Spine/Lift`) |

Blur values are the design blur radius. In Flutter, `BoxShadow.blurRadius` takes the same number.

## Glass surface

`GlassSurface` is the only way to draw glass. It has two looks, chosen by one `GlassQuality` setting.

| Property | Full (`GlassQuality.blur`) | Fallback (`GlassQuality.solid`) |
| -- | -- | -- |
| Background | backdrop blur 24 = `ImageFilter.blur` sigma 12 | none |
| Tint | `color/bg/glass` | `color/bg/glass-solid` |
| Color tint | optional: a color (the book's spine color on the detail page) blended at 24 % over the tint | same |
| Border | 1 px `color/border/glass`, can be left out for full-screen glass | same |
| Noise | monochrome grain at 4 % opacity, 128 px tile | none |
| Shadow | none | `elevation/low` |
| Radius | from the caller, default `radius/md` | same |

`GlassQuality.blur` is the default. YEY-23 decides when Android drops to the fallback.

## Spine

| Property | Value |
| -- | -- |
| Scale | one scale for the whole pile: 345 px = 300 mm at a 393 px wide screen (1.15 px per mm), for length and thickness alike (`SpineMetrics.baseLength`, `longestMm`). It grows with the screen width up to 1.5×. |
| Thickness | the real thickness (`BookSize.thicknessMm`): Google Books' when it has one, else 3 mm of cover + 0.06 mm a page, 240 pages when unknown, 150 mm at most. Drawn at least 8 px thick; the height counter always adds up the real millimetres. |
| Length | the book's real height, drawn at most 300 mm long. Google Books' height, else the size chip: pocket 180 × 110 mm, A5 210 × 148, B5 250 × 176, large 297 × 210. With neither, the class is guessed from the pages (up to 160 pocket, up to 700 A5, more B5) and varies by ±3 % seeded by book id, so a pile of guesses is not a stack of equal bricks. |
| Color | cover dominant color, or the cover-less palette |
| Photo | a photographed spine replaces the drawn cover: cropped, straightened, at most 800 px tall, its top at the spine's left end. The fade (as `color/spine/page-block` at 35 % × age), the page block and the dust are drawn over it. A standing spine turns clockwise, so the photo reads upright. |
| Title | never on a drawn spine; a photo shows whatever is printed on the book |
| Ends | `radius/xs` |
| Shadow | `elevation/low` at rest. `elevation/high` when lifted. |
| Edge | a `size/hairline` in `color/border/cover`, just inside the outline and over everything else, page block included, on a spine whose cover color is near-white: its red, green and blue are all at least `spine/near-white` = 80 % (**new**). Aging does not change the answer. Other colors stand out by themselves and have none. A photographed spine always has it, because the photo's color is not known. It stays when the pile is zoomed out (`elevation/low` does not), goes around the end face of a turned spine, and is drawn on the splash and in the widget picture. A ghost has its dashed outline instead; the edge comes as it turns real (`1 − ghost`). |
| Aging | grows with dong age (`purchasedAt`, else `addedAt`; a re-read starts clean on the day it came back): clean for 30 days, fully aged at 2 years, eased out so it changes faster early. At full age: the cover fades 35 % toward `color/spine/page-block`, the page block becomes `color/spine/page-aged`, and 40 dust specks (radius 0.4–1 px, seeded by book id) sit in the top 3 px under a 1.5 px dust film at 60 % of `color/spine/dust`. Pile spines only. |
| Finish | a Lifetime look for the cover part of a drawn spine (YEY-46), set per book or as its pile's default; see Spine finishes below. |
| Ghost (wish) | a wish book, not bought yet, is a ghost: the whole spine at `spine/ghost-opacity` 45 %, no shadow, never aged, and a dashed outline inset by half its width. The outline is the cover color with its lightness held between 25 % and 60 %, so a white or black cover still shows; stroke `spine/ghost-outline` 1.5 px, dashes `spine/ghost-dash` 4 px with `spine/ghost-gap` 3 px. Same thickness, length and color as a bought spine. |
| End face (turned) | when the pile turns (motion-spec moment 19), the end of the spine nearest you shows a slice of the book behind it: `spine/depth` = 0.35 × the spine's thickness deep, the aged page block colour, with a `spine/cover-board` = 2 px band (hardcover 3.5 px) of the faded cover colour along its top and bottom. A ghost spine's end face has the ghost's opacity. At 0° there is no end face and the spine is drawn exactly as before. |

### Spine finishes

Drawn by `SpineFinishPainter` over the cover, its fade and the page block, and under the dust, so an aged leather book is a dusty leather book. Nothing is an image file. The patterns are seeded by book id and the shades are mixed from black, white and the cover's own (faded) color. The gold is the exception: `#8C6420`, `#CDA349` and `#FFF3C4` are the same in every theme, like spine colors, and belong to the book.

| Finish | What is drawn |
| -- | -- |
| Plain | nothing more; the spine is exactly as before |
| Cloth | a weave of 0.7 px threads every 2 px: dark warp 13 %, dark weft 9 %, light weft 10 %, and 6 light slubs up to 10 % of the length |
| Leather | a grid of 3.2 px pebbles with jittered corners, drawn once into a 208 × 128 px tile that every spine repeats from its own offset, dark creases 13 % and light ones 8 % under them; a rounded sheen (shade 16 %, light 12 %); a dashed stitch 3 px inside the edge, 30 % lighter than the cover (darker on a light cover) |
| Gold foil | two bands, 14 px at the headband and 6 px at 86 % of the length, each between 1 px rules; a bright line crosses them as the spine moves (motion-spec moment 26). Tarnishes up to 35 % toward the cover with age |
| Hardcover | boards of 3.5 px (at most 20 % of the thickness) along the top and bottom, a joint line under each, a rounded back (shade 22 %, light 16 %) and pages set back between the boards. The book's size does not change |

A finish is hidden on a ghost and appears as the ghost turns real (`1 − ghost`). A wish, a book with a spine photo and a phone without Lifetime show no finish; the choice is kept. The desk shows covers, so it has none either.

Four looks that were compared:

| Variant | Look |
| -- | -- |
| A · Flat | solid cover color, nothing else. Cleanest, reads as UI. |
| B · Bound (recommended) | cover color with a 6 % lighter band at 12 % from the left (headband), a 3 % darker bottom edge, and a paper-colored page block on the right end (`paper/100`, 10 px). Reads as a book at a glance, which the v0 draft already pointed to. |
| C · Cloth | B plus a fine diagonal cloth texture at 5 % opacity. Most physical; risky at small thickness. |
| D · Paperback | rounded ends (`radius/sm`), soft top highlight gradient 8 % → 0 %, no page block. Feels light and modern. |

Recommended: **B**, with C's texture kept as an option for the Android performance pass to drop.
