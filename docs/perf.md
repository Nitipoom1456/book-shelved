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
- A desk cover on the network is not waited for. `NetworkImage` has no disk cache, so on every cold start that cover comes from the network. When the splash waited for it, it always hit the 1.2 s cap. Its precache now starts in the background, and the cover fades in when it arrives.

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

## Splash handoff

Recorded on the same emulator (`adb shell screenrecord`) and on the iPhone 16 Pro simulator (`xcrun simctl io booted recordVideo`, debug build).

- **Android 12+.** At first the system splash icon faded out and the Flutter mark faded back in: the mark disappeared for about 150 ms. `MainActivity` now removes the system splash view without its exit animation (`setOnExitAnimationListener { it.remove() }`). The mark then stays still from the native splash to the Flutter one.
- **Android 12+ status bar.** The system splash shows white status bar icons, and the app window showed dark ones from its first frame, so the icons flipped at the handoff. While it holds, the Flutter splash now asks for the same icons as the native splash (`SystemBars.onBrand`: white on Android, the theme's on iOS). It switches to the theme's icons halfway through the background fade (`SystemBars.onCanvas`).
- **iOS.** The mark stays still from the launch screen to the Flutter splash. Frames from that span differ only by video noise: PSNR 45–65 dB against the first launch-screen frame.
- **Android 11 and older** (the `launch_background` window background) isn't recorded yet. No emulator image for it is installed here.

## Frame times

Measured 2026-12-15 for YEY-23, on the same emulator. A profile build of `integration_test/perf_test.dart` seeds 100 books into an in-memory database (the demo library four times, with network covers), boots the real app through `bootstrap`, and traces each flow with `traceAction`. `test_driver/perf_driver.dart` writes one `TimelineSummary` per flow to `build/perf/<flow>.timeline_summary.json`. The display runs at 60 Hz, so the frame budget is 16.7 ms.

| Flow | What the test does |
| -- | -- |
| `pile_scroll` | 4 fast flings up and down the pile: scrolling, wobble and the focus line together |
| `focus_line` | 6 slow 2 s drags, so the focus label changes title many times |
| `hero_to_detail` | Taps a spine and goes back, 3 times: the hero flight both ways |
| `detail_scroll` | Flings the book detail list 6 times, over the full-screen glass |
| `drag_to_desk` | Lifts a spine (700 ms hold) and drags it onto the desk, twice |
| `smash` | Taps Smash on the 100-book pile and waits 4 s while the books on screen fall |

FRAME_TABLE

### How to measure again

```sh
make emulator                   # or a phone; profile builds need a physical device or an arm64 emulator
make perf DEVICE=<id> GLASS=blur  # or GLASS=solid to compare, GLASS=auto for the shipping behaviour
jq '{frames: .frame_count, build_avg: .average_frame_build_time_millis, build_p99: .99th_percentile_frame_build_time_millis, raster_avg: .average_frame_rasterizer_time_millis, raster_p99: .99th_percentile_frame_rasterizer_time_millis, missed_build: .missed_frame_build_budget_count, missed_raster: .missed_frame_rasterizer_budget_count}' build/perf/*.timeline_summary.json
```

`make perf` runs `flutter drive --profile --no-dds --endless-trace-buffer`. The default trace buffer is a ring that keeps only the last second or two of each flow. Without `--no-dds`, `traceAction` on the device is sent to the DDS port on the host, which it cannot reach, and the test fails. The first profile build takes a long time (15 to 55 min here, mostly Gradle).

`GLASS_QUALITY=blur` or `solid` forces the glass quality. Without it a release or profile build starts with blur and drops to solid on its own (below). Load a summary's `.timeline.json` into `chrome://tracing` or Perfetto to see a single frame.
