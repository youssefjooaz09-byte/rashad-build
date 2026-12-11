import 'dart:math' as math;
import 'dart:typed_data';

/// Small, dependency-free audio effects for the "سجّل تلاوتك" recorder.
///
/// The recorder writes plain 16-bit PCM WAV, so an effect is just arithmetic on
/// the samples: no ffmpeg, no native DSP, nothing that can fail on a device.
enum FxPreset { none, echo, mosque, warm, loud }

extension FxLabel on FxPreset {
  String get label => switch (this) {
        FxPreset.none => 'بدون مؤثر',
        FxPreset.echo => 'صدى',
        FxPreset.mosque => 'صدى المسجد',
        FxPreset.warm => 'صوت دافي',
        FxPreset.loud => 'صوت أعلى',
      };
}

class WavData {
  const WavData({required this.samples, required this.sampleRate, required this.channels});
  final Int16List samples;
  final int sampleRate;
  final int channels;
}

/// Reads a canonical 16-bit PCM WAV. Returns null for anything else, so a
/// recording that came out in another format is simply left untouched.
WavData? parseWav(Uint8List bytes) {
  if (bytes.length < 44) return null;
  if (String.fromCharCodes(bytes.sublist(0, 4)) != 'RIFF') return null;
  if (String.fromCharCodes(bytes.sublist(8, 12)) != 'WAVE') return null;

  final view = ByteData.sublistView(bytes);
  var offset = 12;
  var channels = 1;
  var sampleRate = 44100;
  var bits = 16;
  int? dataStart;
  var dataLength = 0;

  while (offset + 8 <= bytes.length) {
    final id = String.fromCharCodes(bytes.sublist(offset, offset + 4));
    final size = view.getUint32(offset + 4, Endian.little);
    final body = offset + 8;
    if (id == 'fmt ') {
      channels = view.getUint16(body + 2, Endian.little);
      sampleRate = view.getUint32(body + 4, Endian.little);
      bits = view.getUint16(body + 14, Endian.little);
    } else if (id == 'data') {
      dataStart = body;
      dataLength = math.min(size, bytes.length - body);
      break;
    }
    offset = body + size + (size.isOdd ? 1 : 0);
  }

  if (dataStart == null || bits != 16) return null;
  final count = dataLength ~/ 2;
  final samples = Int16List(count);
  for (var i = 0; i < count; i++) {
    samples[i] = view.getInt16(dataStart + i * 2, Endian.little);
  }
  return WavData(samples: samples, sampleRate: sampleRate, channels: channels);
}

Uint8List buildWav(Int16List samples, {required int sampleRate, required int channels}) {
  final dataBytes = samples.length * 2;
  final out = Uint8List(44 + dataBytes);
  final view = ByteData.sublistView(out);
  void ascii(int at, String s) {
    for (var i = 0; i < s.length; i++) {
      out[at + i] = s.codeUnitAt(i);
    }
  }

  ascii(0, 'RIFF');
  view.setUint32(4, 36 + dataBytes, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  view.setUint32(16, 16, Endian.little);
  view.setUint16(20, 1, Endian.little);
  view.setUint16(22, channels, Endian.little);
  view.setUint32(24, sampleRate, Endian.little);
  view.setUint32(28, sampleRate * channels * 2, Endian.little);
  view.setUint16(32, channels * 2, Endian.little);
  view.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  view.setUint32(40, dataBytes, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    view.setInt16(44 + i * 2, samples[i], Endian.little);
  }
  return out;
}

int _clamp16(num v) {
  final r = v.round();
  if (r > 32767) return 32767;
  if (r < -32768) return -32768;
  return r;
}

/// A single feedback delay line: the classic "echo" heard in recordings.
Int16List echo(Int16List input, {required int sampleRate, int delayMs = 170, double feedback = 0.35, double mix = 0.45}) {
  final delay = (sampleRate * delayMs / 1000).round().clamp(1, 1 << 20);
  final out = Int16List(input.length);
  final line = Int16List(delay);
  for (var i = 0; i < input.length; i++) {
    final delayed = line[i % delay];
    final value = input[i] + delayed * mix;
    line[i % delay] = _clamp16(input[i] + delayed * feedback);
    out[i] = _clamp16(value);
  }
  return out;
}

/// Four short, unequal delays: a cheap but convincing room/hall tail.
Int16List reverb(Int16List input, {required int sampleRate, double wet = 0.38, double decay = 0.55}) {
  const tapsMs = [29, 37, 41, 53];
  final taps = [for (final ms in tapsMs) (sampleRate * ms / 1000).round().clamp(1, 1 << 20)];
  final longest = taps.reduce(math.max);
  final lines = List<Int16List>.generate(taps.length, (i) => Int16List(longest));
  final out = Int16List(input.length);
  for (var i = 0; i < input.length; i++) {
    var wetSum = 0.0;
    for (var k = 0; k < taps.length; k++) {
      final idx = i % taps[k];
      wetSum += lines[k][idx];
      lines[k][idx] = _clamp16(input[i] + lines[k][idx] * decay);
    }
    out[i] = _clamp16(input[i] * (1 - wet * 0.5) + (wetSum / taps.length) * wet);
  }
  return out;
}

/// A gentle low-pass that takes the harshness off a phone microphone.
Int16List warm(Int16List input, {double alpha = 0.72}) {
  final out = Int16List(input.length);
  var previous = 0.0;
  for (var i = 0; i < input.length; i++) {
    previous = previous * alpha + input[i] * (1 - alpha);
    out[i] = _clamp16(previous);
  }
  return out;
}

/// Raises the level toward full scale without clipping the peaks.
Int16List loud(Int16List input, {double targetPeak = 0.94}) {
  var peak = 0;
  for (final s in input) {
    final a = s.abs();
    if (a > peak) peak = a;
  }
  if (peak == 0) return input;
  final gain = (32767 * targetPeak) / peak;
  if (gain <= 1) return input;
  final out = Int16List(input.length);
  for (var i = 0; i < input.length; i++) {
    out[i] = _clamp16(input[i] * gain);
  }
  return out;
}

/// Applies [preset] to a WAV file. Returns null when the input is not 16-bit
/// PCM, or when no effect was asked for.
Uint8List? applyPreset(Uint8List wav, FxPreset preset) {
  if (preset == FxPreset.none) return null;
  final data = parseWav(wav);
  if (data == null) return null;
  final processed = switch (preset) {
    FxPreset.echo => echo(data.samples, sampleRate: data.sampleRate),
    FxPreset.mosque => reverb(data.samples, sampleRate: data.sampleRate),
    FxPreset.warm => loud(warm(data.samples)),
    FxPreset.loud => loud(data.samples),
    FxPreset.none => data.samples,
  };
  return buildWav(processed, sampleRate: data.sampleRate, channels: data.channels);
}
