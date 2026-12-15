# Sound

Gong Book has one sound: the gong.

## Source and licence

**Made by us.** The gong is synthesized from a recipe: 8 inharmonic partials and a short mallet noise. It uses no recordings or third-party material, so Gong Book owns it and no licence is needed. The Design System README has the same note under Sound.

## Files

| File | Where | Use |
| -- | -- | -- |
| `gong.m4a` (AAC) | `assets/audio/` | the in-app gong when a book is finished (motion-spec moment 11) and "Hear the gong" in Settings |
| `gong.caf` | `ios/Runner/`, in the Runner target's resources | iOS notification sound (YEY-68) |
| `gong.wav` | `android/app/src/main/res/raw/` | Android notification channel sound (YEY-68). `res/raw/keep.xml` keeps it in release builds until a channel uses it. A channel's sound is fixed when the channel is created, so the file must be final before the first release with notifications. |

All three come from the same render: 0.95 s, mono, 48 kHz, peak −1 dBFS at 11 ms, fading to silence.

## Recipe

Sample rate `rate`, length 0.95 s, output starts at zero.

- **Partials:** fundamental 174 Hz. Ratios 1, 1.52, 2.01, 2.48, 2.98, 3.61, 4.23, 5.4 with amplitudes 1, 0.62, 0.5, 0.34, 0.26, 0.18, 0.12, 0.07. Each partial `p` (from 0) is two sines 0.7 Hz either side of its frequency, each at half its amplitude, decaying with time constant `0.42 / (1 + 0.38 p)` s. The pitch starts 0.6 % sharp and glides down: factor `1 + 0.006 e^(−t / 0.08)`. A 3 ms raised-cosine attack.
- **Mallet:** the first 30 ms add white noise (Park–Miller generator, seed 7, scaled to −1…1) through a one-pole low-pass at 2 kHz, at 0.35, decaying with a time constant of 8 ms.
- **End:** a raised-cosine fade over the last 120 ms, then normalise the peak to −1 dBFS.

`gong.caf` and `gong.m4a` are converted from the 48 kHz 16-bit WAV with `afconvert`:

```sh
afconvert -f caff -d LEI16 gong.wav gong.caf
afconvert -f m4af -d aac gong.wav gong.m4a
```
