# Performance

Numbers measured on the app, with the method, so they can be measured again the same way.

## Cold start

Measured 2026-12-11 for YEY-61 (splash). Release APK with the demo library (`flutter build apk --release --dart-define=LOAD_DEMO_DATA=true`; 2 books on the desk, one with a network cover), on the Android emulator `Medium_Phone_API_36.1` (arm64, Android 16) on an Apple silicon Mac. The app was force-stopped before each run, and the demo data was already seeded.

| Measure | Online (6 runs) | Offline (3 runs) |
| -- | -- | -- |
| First frame (`am start -W`, TotalTime) | 166–281 ms, median 188 ms | 168–215 ms |
| Splash ready: pile, desk and on-device desk covers loaded | 35–63 ms after Dart starts | 39–49 ms |
| Exit starts (`SplashCubit` leaving) | 601–602 ms: the 600 ms minimum | 601–603 ms |
| Splash gone, touches on (`SplashCubit` done) | 1522–1536 ms | 1533–1536 ms |

Dart start is when `bootstrap` creates the `SplashCubit`, before the database opens. The ready, exit and done times came from temporary log lines in `SplashCubit`, which aren't in the code.

What this shows:

- Local data is fast enough that the hold always ends at the 600 ms brand minimum, never at the 1.2 s cap.
- Being offline doesn't slow the start.
- A desk cover on the network is not waited for. `NetworkImage` has no disk cache, so on every cold start that cover comes from the network. When the splash waited for it, it always hit the 1.2 s cap. Its precache now starts in the background, and the cover fades in when it arrives. (Until YEY-75. Covers are now kept on disk, see Covers below.)

### How to measure again

```sh
flutter build apk --release --dart-define=LOAD_DEMO_DATA=true
adb install -r build/app/outputs/flutter-apk/app-release.apk
adb shell am start -W -n com.filloft.gongbook/.MainActivity   # once, to seed
adb shell am force-stop com.filloft.gongbook
adb shell am start -W -n com.filloft.gongbook/.MainActivity   # TotalTime
```

For the splash times, print `Stopwatch` times in `SplashCubit.ready`, `_leave` and `left` and read them with `adb logcat`.

Emulator numbers only compare builds on the same machine. Real devices still need measuring: an Android phone, and an iPhone (`flutter run --profile --trace-startup` writes `build/start_up_info.json`). The iOS simulator can't run profile or release builds.

## Covers

Measured 2026-12-16 for YEY-75, on the same emulator, with release APKs with the demo library. Each build got one first launch (seeding, and with YEY-75 downloading the covers), then three cold starts online and three in airplane mode. The time is from `bootstrap` starting to the first desk cover frame on screen, read from two temporary log lines (in `bootstrap` and in the cover fade-in) that aren't in the code.

| Build | Online | Offline |
| -- | -- | -- |
| Before (`main`, `NetworkImage`) | 3885–4695 ms | never: the title card stays |
| After (`FileCoverCache`) | 101–245 ms | 92–115 ms |

What changed:

- **Downloaded once, kept on disk.** `FileCoverCache` (`core/data/covers/`) keeps each online cover in the app support folder (`covers/`), named by a hash of its address. Every cover on every screen takes its image from there: desk, detail, hero, search, confirm step, drag, and the spine color extraction.
- **The library decides what is kept.** `CoverKeeper` watches the library's cover addresses. It downloads any that are missing, one at a time, and deletes files no book uses anymore, so a deleted book's cover goes with it. A screen that needs a cover before its turn downloads it at once, and the cache never asks the network for the same address twice at the same time.
- **The splash waits for kept covers.** A desk cover already on disk counts as on the device, so it is decoded before the splash ends. Covers kept on disk show at about 100 ms, inside the 600 ms brand minimum.
- **The hero has its cover.** Touching a spine decodes its cover at the detail size, about 100 ms before the tap opens the page, so the flight starts with the cover in memory. Moving the focus line does the same for the focused book and the one on each side of it.
- **Late covers fade in.** `BookCover` fades in with `AppMotion.coverFade`, like `CoverThumbnail` already did, instead of popping in.

The first launch after installing still downloads every cover. The time that takes depends on the network and isn't measured here.

## Splash handoff

Recorded on the same emulator (`adb shell screenrecord`) and on the iPhone 16 Pro simulator (`xcrun simctl io booted recordVideo`, debug build).

- **Android 12+.** At first the system splash icon faded out and the Flutter mark faded back in: the mark disappeared for about 150 ms. `MainActivity` now removes the system splash view without its exit animation (`setOnExitAnimationListener { it.remove() }`). The mark then stays still from the native splash to the Flutter one.
- **Android 12+ status bar.** The system splash shows white status bar icons, and the app window showed dark ones from its first frame, so the icons flipped at the handoff. While it holds, the Flutter splash now asks for the same icons as the native splash (`SystemBars.onBrand`: white on Android, the theme's on iOS). It switches to the theme's icons halfway through the background fade (`SystemBars.onCanvas`).
- **iOS.** The mark stays still from the launch screen to the Flutter splash. Frames from that span differ only by video noise: PSNR 45–65 dB against the first launch-screen frame.
- **Android 11 and older** (the `launch_background` window background) isn't recorded yet. No emulator image for it is installed here.

## Frame times

Measured 2026-12-15 for YEY-23, on the same emulator. A profile build of `integration_test/perf_test.dart` seeds 100 books into an in-memory database (the demo library four times, with network covers), boots the real app through `bootstrap`, and records each flow with `traceTimeline`. The test summarizes each flow on the device with `TimelineSummary`, and `test_driver/perf_driver.dart` writes the summaries to `build/perf/<flow>.json`. (Sending whole timelines back ran the app out of memory.) The display runs at 60 Hz, so the frame budget is 16.7 ms.

| Flow | What the test does |
| -- | -- |
| `pile_scroll` | 4 fast flings up and down the pile: scrolling, wobble and the focus line together |
| `focus_line` | 6 slow 2 s drags, so the focus label changes title many times |
| `hero_to_detail` | Taps a spine and goes back, 3 times: the hero flight both ways |
| `detail_scroll` | Flings the book detail list 6 times, over the full-screen glass |
| `drag_to_desk` | Lifts a spine (700 ms hold) and drags it onto the desk, twice |
| `smash` | Taps Smash on the 100-book pile and waits 4 s while the books on screen fall |

| Flow | Glass | Frames | Build avg / p99 (ms) | Raster avg / p99 / worst (ms) | Dropped |
| -- | -- | --: | --: | --: | --: |
| `pile_scroll` | blur | 767 | 2.2 / 6.1 | 16.5 / 21.1 / 112.3 | 5 |
| `pile_scroll` | solid | 775 | 2.2 / 5.5 | 16.2 / 19.2 / 20.4 | 0 |
| `focus_line` | blur | 1020 | 1.4 / 4.1 | 15.4 / 19.8 / 26.1 | 5 |
| `focus_line` | solid | 994 | 1.5 / 4.9 | 5.6 / 17.9 / 433.7 | 6 |
| `hero_to_detail` | blur | 532 | 0.5 / 3 | 16.9 / 29.8 / 80.5 | 16 |
| `hero_to_detail` | solid | 547 | 0.4 / 2.9 | 8 / 19 / 19.7 | 0 |
| `detail_scroll` | blur | 475 | 0.3 / 1.5 | 17.1 / 28 / 126.7 | 11 |
| `detail_scroll` | solid | 463 | 0.3 / 2.4 | 9.7 / 30.9 / 217.8 | 9 |
| `drag_to_desk` | blur | 312 | 1.1 / 4.7 | 16.5 / 28.8 / 43.7 | 3 |
| `drag_to_desk` | solid | 316 | 1.1 / 4.3 | 3.7 / 6.6 / 8.4 | 0 |
| `smash` | blur | 241 | 1.9 / 8 | 15.9 / 18.6 / 19 | 0 |
| `smash` | solid | 240 | 1.9 / 7.4 | 16.1 / 19.8 / 25.4 | 1 |

Smash ran with 17 books on screen. Smash only turns the books on screen into bodies, so the 50 books the ticket names never fall at once on this screen. **Dropped** counts gaps of 25–100 ms between frame starts while the flow is moving, meaning at least one missed vsync. Gaps over 100 ms are pauses in the test and aren't counted. Each flow is a single run, so read differences of a few frames as noise.

What this shows:

- **The emulator can't measure GPU cost.** Its GPU is the Mac's, through OpenGLES (Impeller logs `Using the Impeller rendering backend (OpenGLES)`). Raster time includes the swap waiting for vsync, so it sits near 16 ms even when no frame drops, and `missed_frame_rasterizer_budget_count` counts those frames as misses. Use the dropped column and the blur-vs-solid difference, not the raster budget count.
- **The UI thread is never the problem.** Build p99 stays under 8.2 ms in every flow, Smash and its forge2d step included.
- **The full-screen glass behind the book detail costs the most.** With blur, the hero flight and the detail scroll drop 16 and 11 frames and raster averages 17 ms. With solid, the same flows average 8–10 ms and the hero drops none. Drag to desk shows the same raster gap (16.5 ms against 3.7 ms) with few drops either way. The summary doesn't show which glass region causes it.
- **The pile's own glass doesn't drop frames.** Pile scroll, focus line and Smash drop about as many frames with blur as with solid. The action bar, the settings button and the focus label are small regions. Blur still raises the focus-line raster average from 5.6 to 15.4 ms, so a weaker GPU could feel it there first.
- **The solid outliers** (433 ms in `focus_line`, 218 ms in `detail_scroll`) are single frames. They don't repeat in the blur run, so they aren't glass. The summary doesn't say what caused them.
- **Auto stays on blur here.** A third run with `GLASS=auto` ended with `glass blur` (the test logs the quality at the end), and its numbers match the blur rows. The emulator never misses 1.5 intervals often enough to trip the fallback.

### Theme backgrounds

Measured 2026-12-16 for YEY-34, same emulator and method, `GLASS=auto`, one run each, back to back in one session (`make perf THEME=rain` and `THEME=paper`).

| Flow | Theme | Frames | Build avg / p99 (ms) | Raster avg / p99 / worst (ms) |
| -- | -- | --: | --: | --: |
| `pile_scroll` | Paper | 644 | 5.9 / 35.5 | 20.8 / 102.1 / 139.4 |
| `pile_scroll` | Rain | 690 | 5.4 / 30.2 | 17.6 / 58.3 / 140.7 |
| `focus_line` | Paper | 1010 | 1.9 / 8 | 11.7 / 21.8 / 34.2 |
| `focus_line` | Rain | 1003 | 2.3 / 16 | 9.1 / 24.7 / 65.2 |
| `hero_to_detail` | Paper | 544 | 0.5 / 2.9 | 16.4 / 19.4 / 36.8 |
| `hero_to_detail` | Rain | 542 | 0.6 / 5.5 | 16.4 / 20.7 / 40.4 |
| `detail_scroll` | Paper | 486 | 0.3 / 1.5 | 10.2 / 19.5 / 99.4 |
| `detail_scroll` | Rain | 486 | 0.3 / 1.6 | 16.5 / 18.9 / 20 |
| `drag_to_desk` | Paper | 315 | 1 / 3.9 | 3.6 / 5.5 / 6.5 |
| `drag_to_desk` | Rain | 311 | 1.4 / 11.3 | 7.5 / 27.3 / 50.1 |
| `smash` | Paper | 241 | 3 / 9.1 | 14.5 / 18.6 / 19.6 |
| `smash` | Rain | 211 | 5 / 35.5 | 17.3 / 74.4 / 99.1 |

- **Both runs ended on solid glass.** In this session the emulator was slower than on 2026-12-15: Paper's pile scroll alone missed enough frames to trip the automatic fallback, which it did not do for YEY-23. So these runs can't show whether an animated background trips it sooner.
- **The two themes are mixed.** Rain's pile scroll is lighter than Paper's, and its focus line, drag to desk and Smash have heavier p99 and worst frames. Smash is the one flow where the background, the falling books and forge2d all move at once. With one run each in a noisy session, none of these gaps is clearly beyond noise.
- **Once glass is solid, the background holds still** (by design), so later flows in the Rain run mostly measure a still frame.
- A real phone is needed to settle the cost. Until then, an animated theme on a weak GPU falls back the same way Paper does: solid glass and a still background.

### Christmas decorations

Measured 2026-12-17 for YEY-78, same emulator and method, `GLASS=auto`. Christmas means the red sky, the tree decorations on every book, the desk snow cap and Santa, all on the theme clock. Dropped counts gaps of 25–100 ms, as above. The table is the clean pair, run back to back with nothing else running on the Mac (`make perf THEME=paper`, then `THEME=christmas`), after each book's wire and baubles were cached in a picture.

| Flow | Theme | Frames | Build avg / p99 (ms) | Raster avg / p99 / worst (ms) | Dropped |
| -- | -- | --: | --: | --: | --: |
| `pile_scroll` | Paper | 760 | 4.8 / 23.3 | 15.7 / 32.5 / 101.7 | 19 |
| `pile_scroll` | Christmas | 708 | 4.1 / 16.9 | 18.3 / 38 / 44.2 | 90 |
| `focus_line` | Paper | 1012 | 2.3 / 8.3 | 5.9 / 19.2 / 92.8 | 9 |
| `focus_line` | Christmas | 910 | 3.5 / 20.8 | 18.5 / 37.3 / 50.1 | 120 |
| `hero_to_detail` | Paper | 541 | 0.7 / 5.7 | 13.7 / 19.5 / 55.1 | 3 |
| `hero_to_detail` | Christmas | 541 | 0.5 / 3.2 | 16.5 / 26 / 36.8 | 6 |
| `detail_scroll` | Paper | 488 | 0.4 / 2.8 | 4.5 / 10 / 14.1 | 0 |
| `detail_scroll` | Christmas | 487 | 0.3 / 1.3 | 6.9 / 17 / 29.9 | 0 |
| `drag_to_desk` | Paper | 315 | 1.9 / 9.2 | 12 / 18.7 / 20.2 | 0 |
| `drag_to_desk` | Christmas | 313 | 1.5 / 5.1 | 5.1 / 15.9 / 81.3 | 1 |
| `smash` | Paper | 237 | 2.5 / 19.8 | 15.9 / 27.7 / 40.6 | 5 |
| `smash` | Christmas | 241 | 3 / 7.9 | 15.6 / 18.8 / 19.4 | 0 |

- **Both runs ended on solid glass,** so here the fallback doesn't separate the themes. In an earlier pair (Christmas first, before the picture cache), Christmas tripped it and Paper didn't, and the Christmas pile scroll had a build p99 of 30.7 ms against Paper's 10.3 ms. A third pair ran while tests were running on the Mac and is not counted.
- **The UI thread is fine now.** With the wire and baubles recorded once per book, Christmas builds as fast as Paper.
- **The cost is raster, while the theme still moves.** In the pile scroll and the focus line, Christmas drops 90 and 120 frames against Paper's 19 and 9, with raster averages of about 18 ms against 6–16 ms. Every book's decorations repaint on every clock tick, moving or not, on top of 110 snowflakes. Once glass falls back to solid, the theme holds still, and the later flows measure a still frame.
- **The emulator can't measure GPU cost** (see above), so this has to be settled on a mid-range Android phone. If it drops frames there, the levers, cheapest first: twinkle only a few bulbs per book, put fewer bulbs on each book, or repaint the decorations at a lower rate than the snow. When glass falls back to solid on a slow phone, the sky, the snow and the decorations hold still, so the user sees a still Christmas pile.

### Spine finishes

Measured 2026-12-23 for YEY-46 on the same emulator, `GLASS=blur`: 100 books, the finish set as the pile's default, then 2 fast flings down and up per run. All finishes ran in one session, in one order and then the reverse, with a temporary version of `perf_test.dart` that isn't in the code. The emulator was much slower this day than in the tables above, so only compare the rows with each other.

| Finish | Build | Raster avg (ms), two runs | Raster p99 (ms), two runs |
| -- | -- | --: | --: |
| Plain | first | 62 / 31 | 208 / 140 |
| Cloth | first | 53 / 45 | 259 / 195 |
| Leather | first | **538 / 367** | **1353 / 810** |
| Gold foil | first | 39 / 57 | 97 / 241 |
| Hardcover | first | 54 / 42 | 182 / 117 |
| Plain | after the fix | 20 / 26 | 51 / 74 |
| Cloth | after the fix | 32 / 30 | 64 / 90 |
| Leather | after the fix | 22 / 29 | 42 / 66 |

- **Leather drew thousands of crease lines per spine, every frame.** Now the creases are drawn once into a small tile that all leather spines share, and each spine is one textured rectangle.
- **Cloth may cost a little more than plain.** It is still drawn as lines, a few hundred per spine. The same tile would work for it if a real phone shows a difference.

### The book detail glass

The detail page sits on one full-screen `GlassSurface` over the pile, and the book scrolls over it. That is the full-screen blur behind scrolling content that YEY-23 asks to remove. It is also the costliest glass in the table above. It is not removed yet, because every cheap fix changes how the page looks:

| Blur (today) | Solid fallback |
| -- | -- |
| ![Detail with blur](perf/detail-blur.png) | ![Detail with the solid fallback](perf/detail-solid.png) |

The solid fallback (`color/bg/glass-solid`, 92 %) lets the pile's text show through sharp: the header, the desk and the focus label read behind the book, and the label runs into `BOUGHT`. (The cover is still loading in the right-hand shot.) Ways forward, for the owner to pick:

- an opaque background tinted with the spine color: cheapest, but the page stops being glass;
- blur the pile once into an image when the detail opens, and show that image: keeps today's look, and the blur no longer runs every frame;
- keep the live blur and rely on the glass fallback on slow devices.

Until then, a device that janks on the detail page drops to solid with every other glass, through the fallback below.

Real devices still need measuring with the same command: a mid-range Android phone (Vulkan or GLES, 60 or 90/120 Hz) and an iPhone. No device was connected for YEY-23.

## Glass fallback

`AutoGlassQuality` (`core/design_system/glass/auto_glass_quality.dart`) starts watching frame timings once the splash is done. A frame is slow when its raster phase takes more than 1.5 refresh intervals (25 ms at 60 Hz, 12.5 ms at 120 Hz), the same as missing at least one vsync. When more than 30 of the last 120 frames are slow, every `GlassSurface` switches to the solid fallback for the rest of the session. Only raster time counts, because blur costs GPU time, and dropping it does nothing for a slow build. Debug builds never switch, because their frames are always slow.

The 1.5 interval threshold comes from the emulator: with a threshold of one interval, the swap waiting for vsync alone (raster p99 about 21 ms with no dropped frame) would have switched glass off on a device that isn't janking.

### How to measure again

```sh
make emulator                   # or a phone; profile builds need a physical device or an arm64 emulator
make perf DEVICE=<id> GLASS=blur  # or GLASS=solid to compare, GLASS=auto for the shipping behaviour
jq -r '"\(input_filename): \(.frame_count) frames, build p99 \(."99th_percentile_frame_build_time_millis") ms, raster p99 \(."99th_percentile_frame_rasterizer_time_millis") ms"' build/perf/*.json
```

`make perf` runs `flutter drive --profile --no-dds --endless-trace-buffer`. The default trace buffer is a ring that keeps only the last second or two of each flow. Without `--no-dds`, `traceTimeline` on the device is sent to the DDS port on the host, which it cannot reach, and the test fails. The first profile build takes a long time (15 to 55 min here, mostly Gradle).

`GLASS_QUALITY=blur` or `solid` forces the glass quality. Without it a release or profile build starts with blur and drops to solid on its own (see Glass fallback above).
