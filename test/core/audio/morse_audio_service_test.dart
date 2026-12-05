import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:khurapati_ideas/core/audio/morse_audio_service.dart';

class FakeToneBackend implements ToneBackend {
  final List<String> calls = [];
  final List<double> volumes = [];
  final List<double> frequencies = [];
  int initCount = 0;
  int playCount = 0;
  int stopCount = 0;
  int releaseCount = 0;
  bool sineWaveSet = false;

  @override
  Future<bool> init(int sampleRate) async {
    initCount++;
    calls.add('init($sampleRate)');
    return true;
  }

  @override
  Future<void> setWaveTypeSine() async {
    sineWaveSet = true;
    calls.add('setWaveTypeSine');
  }

  @override
  Future<void> setFrequency(double frequencyHz) async {
    frequencies.add(frequencyHz);
    calls.add('setFrequency($frequencyHz)');
  }

  @override
  Future<void> setVolume(double volume) async {
    volumes.add(volume);
    calls.add('setVolume(${volume.toStringAsFixed(3)})');
  }

  @override
  Future<void> play() async {
    playCount++;
    calls.add('play');
  }

  @override
  Future<void> stop() async {
    stopCount++;
    calls.add('stop');
  }

  @override
  Future<void> release() async {
    releaseCount++;
    calls.add('release');
  }
}

void main() {
  group('MorseTiming', () {
    test('computes standard timing at default 15 WPM', () {
      const timing = MorseTiming();
      expect(timing.wpm, 15);
      expect(timing.ditDuration, const Duration(milliseconds: 80));
      expect(timing.dahDuration, const Duration(milliseconds: 240));
      expect(timing.intraCharacterGap, const Duration(milliseconds: 80));
      expect(timing.interCharacterGap, const Duration(milliseconds: 240));
      expect(timing.wordGap, const Duration(milliseconds: 560));
    });

    test('scales timing proportionally with WPM', () {
      const fast = MorseTiming(wpm: 20);
      expect(fast.ditDuration, const Duration(milliseconds: 60));
      expect(fast.dahDuration, const Duration(milliseconds: 180));
      expect(fast.intraCharacterGap, const Duration(milliseconds: 60));
      expect(fast.interCharacterGap, const Duration(milliseconds: 180));
      expect(fast.wordGap, const Duration(milliseconds: 420));

      const slow = MorseTiming(wpm: 10);
      expect(slow.ditDuration, const Duration(milliseconds: 120));
      expect(slow.dahDuration, const Duration(milliseconds: 360));
      expect(slow.wordGap, const Duration(milliseconds: 840));
    });
  });

  group('MorseAudioService', () {
    test('uses 700 Hz and 15 WPM defaults and clamps configuration', () async {
      final backend = FakeToneBackend();
      final service = MorseAudioService(
        backend: backend,
        wait: (_) async {},
      );
      addTearDown(service.dispose);

      expect(service.frequencyHz, 700.0);
      expect(service.wpm, 15);

      await service.setFrequency(300.0);
      expect(service.frequencyHz, 500.0);

      await service.setFrequency(1400.0);
      expect(service.frequencyHz, 1000.0);

      service.setWpm(2);
      expect(service.wpm, 5);
      service.setWpm(99);
      expect(service.wpm, 40);
    });

    test('plays smooth volume envelope and emits states for character A',
        () async {
      final backend = FakeToneBackend();
      final waits = <Duration>[];
      final service = MorseAudioService(
        backend: backend,
        wait: (d) async {
          waits.add(d);
        },
      );
      addTearDown(service.dispose);

      final states = <MorsePlaybackState>[];
      final sub = service.playbackStream.listen(states.add);
      addTearDown(sub.cancel);

      await service.playCharacter('A', playbackId: 'char_a');
      await Future<void>.delayed(Duration.zero);

      expect(backend.initCount, 1);
      expect(backend.sineWaveSet, isTrue);
      expect(backend.frequencies, contains(700.0));
      expect(backend.playCount, 1);
      expect(backend.stopCount, 1);
      expect(backend.volumes.first, 0.0);
      expect(backend.volumes.last, 0.0);
      expect(backend.volumes.any((v) => v > 0.0 && v < 0.8), isTrue);
      expect(backend.volumes.any((v) => (v - 0.8).abs() < 0.001), isTrue);

      expect(waits, contains(const Duration(milliseconds: 80)));

      expect(states.length, 3);
      expect(states[0].isPlaying, isTrue);
      expect(states[0].activeCharacter, 'A');
      expect(states[0].activeSymbol, '.');
      expect(states[0].playbackId, 'char_a');

      expect(states[1].isPlaying, isTrue);
      expect(states[1].activeCharacter, 'A');
      expect(states[1].activeSymbol, '-');

      expect(states[2], const MorsePlaybackState.idle());
      expect(service.isPlaying, isFalse);
    });

    test('plays symbols like @ and \$ cleanly', () async {
      final backend = FakeToneBackend();
      final service = MorseAudioService(
        backend: backend,
        wait: (_) async {},
      );
      addTearDown(service.dispose);

      final states = <MorsePlaybackState>[];
      final sub = service.playbackStream.listen(states.add);
      addTearDown(sub.cancel);

      await service.playCharacter('@');
      expect(
        states.where((s) => s.isPlaying).map((s) => s.activeSymbol).join(),
        '.--.-.',
      );

      states.clear();
      await service.playCharacter('\$');
      expect(
        states.where((s) => s.isPlaying).map((s) => s.activeSymbol).join(),
        '...-..-',
      );
    });

    test('uses inter-character and word gaps when playing text', () async {
      final backend = FakeToneBackend();
      final waits = <Duration>[];
      final service = MorseAudioService(
        backend: backend,
        wait: (d) async {
          waits.add(d);
        },
      );
      addTearDown(service.dispose);

      final states = <MorsePlaybackState>[];
      final sub = service.playbackStream.listen(states.add);
      addTearDown(sub.cancel);

      await service.playText('ET A', playbackId: 'encode_0');
      await Future<void>.delayed(Duration.zero);

      expect(waits, contains(const Duration(milliseconds: 240)));
      expect(waits, contains(const Duration(milliseconds: 560)));

      final playingStates = states.where((s) => s.isPlaying).toList();
      expect(playingStates.map((s) => s.activeCharacter).toList(), [
        'E',
        'T',
        'A',
        'A',
      ]);
      expect(playingStates.map((s) => s.activeCharacterIndex).toList(), [
        0,
        1,
        3,
        3,
      ]);
      expect(playingStates.map((s) => s.activeMorseGroupIndex).toList(), [
        0,
        1,
        2,
        2,
      ]);
      expect(states.last, const MorsePlaybackState.idle());
    });

    test('plays Morse sequence with letter and word gaps and decodes labels',
        () async {
      final backend = FakeToneBackend();
      final waits = <Duration>[];
      final service = MorseAudioService(
        backend: backend,
        wait: (d) async {
          waits.add(d);
        },
      );
      addTearDown(service.dispose);

      final states = <MorsePlaybackState>[];
      final sub = service.playbackStream.listen(states.add);
      addTearDown(sub.cancel);

      await service.playMorseSequence('. - / .-');

      expect(waits, contains(const Duration(milliseconds: 240)));
      expect(waits, contains(const Duration(milliseconds: 560)));

      final chars = states
          .where((s) => s.isPlaying)
          .map((s) => s.activeCharacter)
          .toList();
      expect(chars, ['E', 'T', 'A', 'A']);
    });

    test('stop cancels active playback and returns to idle state', () async {
      final backend = FakeToneBackend();
      final gate = Completer<void>();
      int waitCount = 0;

      final service = MorseAudioService(
        backend: backend,
        wait: (d) async {
          waitCount++;
          if (waitCount == 2) {
            await gate.future;
          }
        },
      );
      addTearDown(service.dispose);

      final states = <MorsePlaybackState>[];
      final sub = service.playbackStream.listen(states.add);
      addTearDown(sub.cancel);

      final future = service.playText('SOS');
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(service.isPlaying, isTrue);

      await service.stop();
      gate.complete();
      await future;
      await Future<void>.delayed(Duration.zero);

      expect(service.isPlaying, isFalse);
      expect(service.currentState, const MorsePlaybackState.idle());
      expect(states.last, const MorsePlaybackState.idle());
      expect(backend.stopCount, greaterThanOrEqualTo(1));
    });
  });
}
