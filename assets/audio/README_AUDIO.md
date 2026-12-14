# Azan & Alert Audio Assets

This folder bundles three lightweight, royalty-free, zero-dependency PCM `.wav` alert tones generated locally for offline use:
- `subtle_wood_chime.wav` — Warm harmonic wood chime (528 Hz / 792 Hz).
- `subtle_dew_drop.wav` — Two-note chime (660 Hz -> 880 Hz).
- `short_azan_takbir.wav` — Gentle Hijaz-scale 4-note takbir chime sequence.

## Adding Full Studio Muazzin Voices (Optional)
`AzanAudioService` automatically resolves full-length Muazzin recordings if you place MP3 files in either:
1. `assets/audio/` (and register them in `pubspec.yaml`), or
2. The device's app documents folder under `azan_voices/` using these exact filenames:
   - `makkah_full.mp3` (Makkah Al-Mukarramah)
   - `madinah_full.mp3` (Masjid An-Nabawi)
   - `alafasy_full.mp3` (Al-Quds / Mishary style)
   - `nusantara_full.mp3` (Masjid Negara Nusantara)

When full studio MP3 files are not present on disk, `AzanAudioService` gracefully falls back to `short_azan_takbir.wav` and displays the synchronized Azan recitation modal in the foreground.
