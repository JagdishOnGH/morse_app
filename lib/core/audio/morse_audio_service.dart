import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:khurapati_ideas/feature/encode_decode/core_logic.dart';
import 'package:sound_generator/sound_generator.dart';
import 'package:sound_generator/waveTypes.dart';

class MorseTiming {
  final int wpm;

  const MorseTiming({this.wpm = 15}) : assert(wpm > 0);

  Duration get ditDuration =>
      Duration(microseconds: (1200000 / wpm).round());

  Duration get dahDuration => ditDuration * 3;

  Duration get intraCharacterGap => ditDuration;

  Duration get interCharacterGap => ditDuration * 3;

  Duration get wordGap => ditDuration * 7;
}

class MorsePlaybackState {
  final bool isPlaying;
  final String? activeCharacter;
  final int? activeCharacterIndex;
  final int? activeMorseGroupIndex;
  final String? activeSymbol;
  final String? playbackId;

  const MorsePlaybackState({
    required this.isPlaying,
    this.activeCharacter,
    this.activeCharacterIndex,
    this.activeMorseGroupIndex,
    this.activeSymbol,
    this.playbackId,
  });

  const MorsePlaybackState.idle()
      : isPlaying = false,
        activeCharacter = null,
        activeCharacterIndex = null,
        activeMorseGroupIndex = null,
        activeSymbol = null,
        playbackId = null;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MorsePlaybackState &&
        other.isPlaying == isPlaying &&
        other.activeCharacter == activeCharacter &&
        other.activeCharacterIndex == activeCharacterIndex &&
        other.activeMorseGroupIndex == activeMorseGroupIndex &&
        other.activeSymbol == activeSymbol &&
        other.playbackId == playbackId;
  }

  @override
  int get hashCode => Object.hash(
        isPlaying,
        activeCharacter,
        activeCharacterIndex,
        activeMorseGroupIndex,
        activeSymbol,
        playbackId,
      );
}

abstract class ToneBackend {
  Future<bool> init(int sampleRate);
  Future<void> setWaveTypeSine();
  Future<void> setFrequency(double frequencyHz);
  Future<void> setVolume(double volume);
  Future<void> play();
  Future<void> stop();
  Future<void> release();
}

class SoundGeneratorToneBackend implements ToneBackend {
  @override
  Future<bool> init(int sampleRate) {
    return SoundGenerator.init(sampleRate);
  }

  @override
  Future<void> setWaveTypeSine() async {
    SoundGenerator.setWaveType(waveTypes.SINUSOIDAL);
  }

  @override
  Future<void> setFrequency(double frequencyHz) async {
    SoundGenerator.setFrequency(frequencyHz);
  }

  @override
  Future<void> setVolume(double volume) async {
    SoundGenerator.setVolume(volume);
  }

  @override
  Future<void> play() async {
    SoundGenerator.play();
  }

  @override
  Future<void> stop() async {
    SoundGenerator.stop();
  }

  @override
  Future<void> release() async {
    SoundGenerator.release();
  }
}

class MorseAudioService {
  static const double defaultFrequencyHz = 700.0;
  static const double minFrequencyHz = 500.0;
  static const double maxFrequencyHz = 1000.0;
  static const int defaultWpm = 15;
  static const int minWpm = 5;
  static const int maxWpm = 40;
  static const int defaultSampleRate = 44100;
  static const double defaultVolume = 0.8;

  final ToneBackend _backend;
  final EncodeDecodeCoreLogic _coreLogic;
  final Future<void> Function(Duration) _wait;
  final int _sampleRate;

  double _frequencyHz;
  int _wpm;
  double _volume;
  bool _initialized = false;
  bool _disposed = false;
  int _playbackToken = 0;

  final ValueNotifier<MorsePlaybackState> stateNotifier =
      ValueNotifier<MorsePlaybackState>(const MorsePlaybackState.idle());
  final StreamController<MorsePlaybackState> _stateController =
      StreamController<MorsePlaybackState>.broadcast();

  void Function(MorsePlaybackState state)? onPlaybackStateChanged;

  MorseAudioService({
    ToneBackend? backend,
    EncodeDecodeCoreLogic? coreLogic,
    double frequencyHz = defaultFrequencyHz,
    int wpm = defaultWpm,
    double volume = defaultVolume,
    Future<void> Function(Duration)? wait,
    int sampleRate = defaultSampleRate,
    this.onPlaybackStateChanged,
  })  : _backend = backend ?? SoundGeneratorToneBackend(),
        _coreLogic = coreLogic ?? EncodeDecodeCoreLogic(),
        _frequencyHz = frequencyHz.clamp(minFrequencyHz, maxFrequencyHz),
        _wpm = wpm.clamp(minWpm, maxWpm),
        _volume = volume.clamp(0.0, 1.0),
        _wait = wait ?? Future<void>.delayed,
        _sampleRate = sampleRate;

  double get frequencyHz => _frequencyHz;
  int get wpm => _wpm;
  double get volume => _volume;
  MorseTiming get timing => MorseTiming(wpm: _wpm);
  MorsePlaybackState get currentState => stateNotifier.value;
  bool get isPlaying => stateNotifier.value.isPlaying;
  Stream<MorsePlaybackState> get playbackStream => _stateController.stream;

  Future<void> setFrequency(double hz) async {
    _frequencyHz = hz.clamp(minFrequencyHz, maxFrequencyHz);
    if (_initialized) {
      await _backend.setFrequency(_frequencyHz);
    }
  }

  void setWpm(int wpm) {
    _wpm = wpm.clamp(minWpm, maxWpm);
  }

  void setVolume(double volume) {
    _volume = volume.clamp(0.0, 1.0);
  }

  Future<void> playDit({String? playbackId}) {
    return playPattern('.', playbackId: playbackId);
  }

  Future<void> playDah({String? playbackId}) {
    return playPattern('-', playbackId: playbackId);
  }

  Future<void> playCharacter(String character, {String? playbackId}) async {
    final normalized = character.toUpperCase();
    final pattern = _coreLogic.morseForCharacter(normalized);
    if (pattern == null || pattern.isEmpty) return;
    await playPattern(
      pattern,
      characterLabel: normalized,
      playbackId: playbackId,
    );
  }

  Future<void> playPattern(
    String pattern, {
    String? characterLabel,
    String? playbackId,
  }) async {
    final trimmed = pattern.trim();
    if (trimmed.isEmpty) return;
    if (trimmed.contains(' ') || trimmed.contains('/')) {
      await playMorseSequence(
        trimmed,
        characterLabel: characterLabel,
        playbackId: playbackId,
      );
      return;
    }

    final symbols = trimmed
        .split('')
        .where((s) => s == '.' || s == '-')
        .toList();
    if (symbols.isEmpty) return;

    await _runPlayback(
      playbackId: playbackId,
      runner: (token) async {
        await _playCharacterSymbols(
          symbols: symbols,
          characterLabel: characterLabel,
          characterIndex: 0,
          morseGroupIndex: 0,
          playbackId: playbackId,
          token: token,
        );
      },
    );
  }

  Future<void> playText(String text, {String? playbackId}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    await _runPlayback(
      playbackId: playbackId,
      runner: (token) async {
        bool hasPlayedAny = false;
        bool pendingWordGap = false;
        int morseGroupIndex = 0;

        for (int i = 0; i < trimmed.length; i++) {
          if (_isCancelled(token)) return;
          final rawChar = trimmed[i];
          if (rawChar.trim().isEmpty) {
            if (hasPlayedAny) {
              pendingWordGap = true;
            }
            continue;
          }

          final upper = rawChar.toUpperCase();
          final pattern = _coreLogic.morseForCharacter(upper);
          if (pattern == null || pattern.isEmpty) {
            continue;
          }

          if (hasPlayedAny) {
            final gap =
                pendingWordGap ? timing.wordGap : timing.interCharacterGap;
            await _playGap(gap, token);
            if (_isCancelled(token)) return;
          }
          pendingWordGap = false;

          final symbols = pattern
              .split('')
              .where((s) => s == '.' || s == '-')
              .toList();
          if (symbols.isEmpty) continue;

          await _playCharacterSymbols(
            symbols: symbols,
            characterLabel: upper,
            characterIndex: i,
            morseGroupIndex: morseGroupIndex,
            playbackId: playbackId,
            token: token,
          );
          if (_isCancelled(token)) return;

          hasPlayedAny = true;
          morseGroupIndex++;
        }
      },
    );
  }

  Future<void> playMorseSequence(
    String morse, {
    String? characterLabel,
    String? playbackId,
  }) async {
    final trimmed = morse.trim();
    if (trimmed.isEmpty) return;

    final rawWords = trimmed.split('/');

    await _runPlayback(
      playbackId: playbackId,
      runner: (token) async {
        bool hasPlayedWord = false;
        int morseGroupIndex = 0;

        for (final rawWord in rawWords) {
          if (_isCancelled(token)) return;
          final groups = rawWord
              .trim()
              .split(RegExp(r'\s+'))
              .where((g) => g.isNotEmpty)
              .toList();
          if (groups.isEmpty) {
            if (hasPlayedWord) {
              await _playGap(timing.wordGap, token);
              if (_isCancelled(token)) return;
            }
            continue;
          }

          if (hasPlayedWord) {
            await _playGap(timing.wordGap, token);
            if (_isCancelled(token)) return;
          }

          bool hasPlayedGroup = false;
          for (final group in groups) {
            if (_isCancelled(token)) return;
            final symbols = group
                .split('')
                .where((s) => s == '.' || s == '-')
                .toList();
            if (symbols.isEmpty) continue;

            if (hasPlayedGroup) {
              await _playGap(timing.interCharacterGap, token);
              if (_isCancelled(token)) return;
            }

            final decodedChar =
                characterLabel ?? _coreLogic.characterForMorse(symbols.join());

            await _playCharacterSymbols(
              symbols: symbols,
              characterLabel: decodedChar,
              characterIndex: morseGroupIndex,
              morseGroupIndex: morseGroupIndex,
              playbackId: playbackId,
              token: token,
            );
            if (_isCancelled(token)) return;

            hasPlayedGroup = true;
            morseGroupIndex++;
          }

          if (hasPlayedGroup) {
            hasPlayedWord = true;
          }
        }
      },
    );
  }

  Future<void> stop() async {
    _playbackToken++;
    if (_initialized) {
      try {
        await _backend.setVolume(0.0);
        await _backend.stop();
      } catch (_) {}
    }
    _emitState(const MorsePlaybackState.idle());
  }

  Future<void> warmup() async {
    if (_disposed) return;
    await _ensureInitialized();
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stop();
    if (_initialized) {
      try {
        await _backend.release();
      } catch (_) {}
      _initialized = false;
    }
    await _stateController.close();
    stateNotifier.dispose();
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    final ok = await _backend.init(_sampleRate);
    _initialized = ok;
  }

  Future<void> _runPlayback({
    required String? playbackId,
    required Future<void> Function(int token) runner,
  }) async {
    if (_disposed) return;
    final token = ++_playbackToken;
    await _ensureInitialized();
    if (_isCancelled(token) || !_initialized) return;

    await _backend.setVolume(0.0);
    await _backend.setWaveTypeSine();
    await _backend.setFrequency(_frequencyHz);
    await _backend.play();
    await _wait(const Duration(milliseconds: 65));
    if (_isCancelled(token)) {
      await _finishPlayback(token);
      return;
    }

    try {
      await runner(token);
    } finally {
      await _finishPlayback(token);
    }
  }

  Future<void> _finishPlayback(int token) async {
    if (token != _playbackToken) return;
    try {
      await _backend.setVolume(0.0);
      await _wait(const Duration(milliseconds: 20));
      if (token != _playbackToken) return;
      await _backend.stop();
    } catch (_) {}
    if (token == _playbackToken) {
      _emitState(const MorsePlaybackState.idle());
    }
  }

  Future<void> _playCharacterSymbols({
    required List<String> symbols,
    required String? characterLabel,
    required int characterIndex,
    required int morseGroupIndex,
    required String? playbackId,
    required int token,
  }) async {
    for (int i = 0; i < symbols.length; i++) {
      if (_isCancelled(token)) return;
      final symbol = symbols[i];
      _emitState(
        MorsePlaybackState(
          isPlaying: true,
          activeCharacter: characterLabel,
          activeCharacterIndex: characterIndex,
          activeMorseGroupIndex: morseGroupIndex,
          activeSymbol: symbol,
          playbackId: playbackId,
        ),
      );

      final duration =
          symbol == '-' ? timing.dahDuration : timing.ditDuration;
      await _playToneWithEnvelope(duration, token);
      if (_isCancelled(token)) return;

      if (i < symbols.length - 1) {
        await _playGap(timing.intraCharacterGap, token);
      }
    }
  }

  Future<void> _playToneWithEnvelope(Duration duration, int token) async {
    final totalMicros = duration.inMicroseconds;
    if (totalMicros <= 0) return;

    const int steps = 4;
    final int maxRampMicros = 8000;
    final int rampMicros = min(maxRampMicros, totalMicros ~/ 4);
    final int stepMicros = rampMicros > 0 ? rampMicros ~/ steps : 0;
    final int actualRampMicros = stepMicros * steps;
    final int holdMicros = max(0, totalMicros - (actualRampMicros * 2));

    if (stepMicros > 0) {
      for (int s = 1; s <= steps; s++) {
        if (_isCancelled(token)) return;
        final gain = 0.5 * (1 - cos(pi * s / steps));
        await _backend.setVolume(_volume * gain);
        await _wait(Duration(microseconds: stepMicros));
      }
    } else {
      await _backend.setVolume(_volume);
    }

    if (_isCancelled(token)) return;
    if (holdMicros > 0) {
      await _wait(Duration(microseconds: holdMicros));
    }

    if (stepMicros > 0) {
      for (int s = 1; s <= steps; s++) {
        if (_isCancelled(token)) return;
        final gain = 0.5 * (1 + cos(pi * s / steps));
        await _backend.setVolume(_volume * gain);
        await _wait(Duration(microseconds: stepMicros));
      }
    }

    await _backend.setVolume(0.0);
  }

  Future<void> _playGap(Duration duration, int token) async {
    if (_isCancelled(token)) return;
    await _backend.setVolume(0.0);
    await _wait(duration);
  }

  bool _isCancelled(int token) => _disposed || token != _playbackToken;

  void _emitState(MorsePlaybackState state) {
    if (_disposed) return;
    stateNotifier.value = state;
    if (!_stateController.isClosed) {
      _stateController.add(state);
    }
    onPlaybackStateChanged?.call(state);
  }
}
