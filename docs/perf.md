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
