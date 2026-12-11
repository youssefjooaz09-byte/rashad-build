import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:basair/core/audio_fx.dart';

Int16List _tone(int n, {int amplitude = 8000}) =>
    Int16List.fromList(List<int>.generate(n, (i) => (i % 40 < 20 ? amplitude : -amplitude)));

void main() {
  test('a WAV round-trips through build and parse', () {
    final samples = _tone(2000);
    final wav = buildWav(samples, sampleRate: 44100, channels: 1);
    final parsed = parseWav(wav);
    expect(parsed, isNotNull);
    expect(parsed!.sampleRate, 44100);
    expect(parsed.channels, 1);
    expect(parsed.samples.length, samples.length);
    expect(parsed.samples[10], samples[10]);
  });

  test('echo leaves a decaying tail after the input stops', () {
    final input = Int16List(44100); // one second of silence
    for (var i = 0; i < 4410; i++) {
      input[i] = 12000; // a tenth of a second of signal
    }
    final out = echo(input, sampleRate: 44100);
    expect(out.length, input.length);
    // One delay is 170 ms, so the first repeat lands near sample 7500 and the
    // next one near 15000, each quieter than the one before it.
    expect(out[7597].abs(), greaterThan(0));
    expect(out[7597].abs(), lessThan(12000));
    expect(out[15094].abs(), greaterThan(0));
    expect(out[15094].abs(), lessThan(out[7597].abs()));
  });

  test('loud raises the level but never clips', () {
    final input = _tone(1000, amplitude: 4000);
    final out = loud(input);
    final peak = out.map((s) => s.abs()).reduce((a, b) => a > b ? a : b);
    expect(peak, greaterThan(4000));
    expect(peak, lessThanOrEqualTo(32767));
  });

  test('warm smooths a square wave instead of passing it through', () {
    final input = _tone(500);
    final out = warm(input);
    expect(out[1].abs(), lessThan(input[1].abs()));
  });

  test('applyPreset returns nothing for "no effect" and for non-PCM input', () {
    final wav = buildWav(_tone(400), sampleRate: 22050, channels: 1);
    expect(applyPreset(wav, FxPreset.none), isNull);
    expect(applyPreset(Uint8List.fromList(List.filled(100, 7)), FxPreset.echo), isNull);
    final processed = applyPreset(wav, FxPreset.mosque);
    expect(processed, isNotNull);
    expect(parseWav(processed!)!.samples.length, 400);
  });
}
