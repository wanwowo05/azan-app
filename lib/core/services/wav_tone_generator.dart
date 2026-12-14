import 'dart:math' as math;
import 'dart:typed_data';

/// Pure-Dart RIFF/PCM WAV byte builder for fallback notification/preview tones.
class WavToneGenerator {
  static Uint8List buildChimeBytes({
    double frequencyHz = 528.0,
    double durationSec = 0.75,
    int sampleRate = 22050,
  }) {
    final numSamples = (sampleRate * durationSec).round();
    final dataSize = numSamples * 2;
    final totalSize = 44 + dataSize;
    final data = ByteData(totalSize);

    // RIFF header
    void writeAscii(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        data.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    data.setUint32(4, 36 + dataSize, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    data.setUint32(16, 16, Endian.little); // PCM chunk size
    data.setUint16(20, 1, Endian.little); // PCM format
    data.setUint16(22, 1, Endian.little); // Mono
    data.setUint32(24, sampleRate, Endian.little);
    data.setUint32(28, sampleRate * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    data.setUint32(40, dataSize, Endian.little);

    for (var i = 0; i < numSamples; i++) {
      final t = i / sampleRate;
      final attack = math.min(1.0, t / 0.015);
      final env = attack * math.exp(-4.5 * t);
      final sample = 0.55 *
          env *
          (math.sin(2.0 * math.pi * frequencyHz * t) +
              0.35 * math.sin(2.0 * math.pi * (frequencyHz * 1.5) * t));
      final pcm = (sample.clamp(-1.0, 1.0) * 28000).round();
      data.setInt16(44 + i * 2, pcm, Endian.little);
    }

    return data.buffer.asUint8List();
  }
}
