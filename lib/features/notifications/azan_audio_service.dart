import 'package:audioplayers/audioplayers.dart';
import 'package:azan_app/core/models/app_settings.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/services/wav_tone_generator.dart';
import 'package:azan_app/features/notifications/azan_voice_resolver_stub.dart'
    if (dart.library.io) 'package:azan_app/features/notifications/azan_voice_resolver_io.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Offline Azan & subtle alert audio engine backed by [AudioPlayer].
/// Supports foreground full Azan modal playback, short takbir clips, subtle
/// bundled WAV chimes, and optional user-provided studio Muazzin MP3 files.
class AzanAudioService {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;

  bool get isPlaying => _isPlaying;

  Future<void> playPreview({
    required PrayerSoundMode mode,
    required MuazzinVoice voice,
    required SubtleToneId subtleTone,
  }) async {
    await stop();
    if (mode == PrayerSoundMode.silent || mode == PrayerSoundMode.vibrateOnly) {
      return;
    }

    try {
      await _player.setReleaseMode(ReleaseMode.stop);
      _isPlaying = true;
      if (mode == PrayerSoundMode.subtleTone) {
        await _player.play(AssetSource(subtleTone.assetPath));
        return;
      }
      if (mode == PrayerSoundMode.fullAzan) {
        final customMp3 =
            await resolveCustomMuazzinFilePath(voice.mp3Filename);
        if (customMp3 != null) {
          await _player.play(DeviceFileSource(customMp3));
          return;
        }
      }
      // Short Azan clip (also clean fallback when full MP3 pack isn't placed on disk)
      await _player.play(AssetSource('audio/short_azan_takbir.wav'));
    } catch (_) {
      // Fallback pure-Dart generated WAV tone
      try {
        final bytes = WavToneGenerator.buildChimeBytes();
        await _player.play(BytesSource(bytes));
      } catch (_) {
        _isPlaying = false;
      }
    }
  }

  Future<void> stop() async {
    _isPlaying = false;
    try {
      await _player.stop();
    } catch (_) {}
  }

  void dispose() {
    _player.dispose();
  }
}

final azanAudioServiceProvider = Provider<AzanAudioService>((ref) {
  final svc = AzanAudioService();
  ref.onDispose(svc.dispose);
  return svc;
});

/// Foreground Full Azan modal sheet displaying selected Muazzin voice,
/// Fajr-specific "As-salatu khayrun minan-nawm" indicator, and one-tap stop.
class ForegroundAzanSheet extends ConsumerStatefulWidget {
  final PrayerWindow prayer;
  final MuazzinVoice voice;
  final SubtleToneId subtleTone;

  const ForegroundAzanSheet({
    super.key,
    required this.prayer,
    required this.voice,
    required this.subtleTone,
  });

  @override
  ConsumerState<ForegroundAzanSheet> createState() =>
      _ForegroundAzanSheetState();
}

class _ForegroundAzanSheetState extends ConsumerState<ForegroundAzanSheet> {
  @override
  void initState() {
    super.initState();
    ref.read(azanAudioServiceProvider).playPreview(
          mode: PrayerSoundMode.fullAzan,
          voice: widget.voice,
          subtleTone: widget.subtleTone,
        );
  }

  @override
  void dispose() {
    ref.read(azanAudioServiceProvider).stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFajr = widget.prayer == PrayerWindow.fajr;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.mosque_rounded, size: 40),
            const SizedBox(height: 12),
            Text(
              'Azan • ${widget.prayer.displayName}',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              widget.voice.displayName,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 18),
            const Text(
              'اللَّهُ أَكْبَرُ اللَّهُ أَكْبَرُ\nأَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا اللَّهُ\nأَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ اللَّهِ\nحَيَّ عَلَى الصَّلَاةِ • حَيَّ عَلَى الْفَلَاحِ',
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(fontSize: 19, height: 1.7),
            ),
            if (isFajr) ...[
              const SizedBox(height: 8),
              const Text(
                'الصَّلَاةُ خَيْرٌ مِنَ النَّوْمِ',
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.stop_circle_outlined),
                label: const Text('Stop Azan'),
                onPressed: () {
                  ref.read(azanAudioServiceProvider).stop();
                  Navigator.of(context).pop();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
