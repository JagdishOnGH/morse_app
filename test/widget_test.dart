import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khurapati_ideas/core/audio/morse_audio_service.dart';
import 'package:khurapati_ideas/core/di/get_it_setup.dart';
import 'package:khurapati_ideas/feature/learn/pages/all_learning_page.dart';
import 'package:khurapati_ideas/feature/learn/pages/learning_page.dart';
import 'package:khurapati_ideas/main.dart';

class WidgetFakeToneBackend implements ToneBackend {
  int playCount = 0;
  int stopCount = 0;
  final List<double> frequencies = [];

  @override
  Future<bool> init(int sampleRate) async => true;

  @override
  Future<void> play() async {
    playCount++;
  }

  @override
  Future<void> release() async {}

  @override
  Future<void> setFrequency(double frequencyHz) async {
    frequencies.add(frequencyHz);
  }

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> setWaveTypeSine() async {}

  @override
  Future<void> stop() async {
    stopCount++;
  }
}

void main() {
  late WidgetFakeToneBackend fakeBackend;
  late MorseAudioService audioService;

  setUp(() async {
    await sl.reset();
    fakeBackend = WidgetFakeToneBackend();
    audioService = MorseAudioService(
      backend: fakeBackend,
      wait: (_) async {},
    );
    sl.registerSingleton<MorseAudioService>(audioService);
  });

  tearDown(() async {
    await audioService.dispose();
    await sl.reset();
  });

  testWidgets(
      'Learn tile opens LearningPage silently and plays audio only on button tap',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Learn Morse Code'), findsOneWidget);
    expect(find.text('Learn'), findsOneWidget);
    expect(find.text('Encode'), findsOneWidget);
    expect(find.text('Decode'), findsOneWidget);

    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();

    expect(fakeBackend.playCount, 0);
    expect(find.text('.-'), findsOneWidget);
    expect(find.text('Play Morse Audio'), findsOneWidget);

    await tester.ensureVisible(find.text('Play Morse Audio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play Morse Audio'));
    await tester.pumpAndSettle();

    expect(fakeBackend.playCount, 1);
  });

  testWidgets('AllLearningPage symbol grid opens @ silently and plays on button',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AllLearningPage(
          title: 'Morse To Symbols',
          type: LearningType.Symbol,
        ),
      ),
    );

    await tester.tap(find.text('@'));
    await tester.pumpAndSettle();

    expect(fakeBackend.playCount, 0);
    expect(find.text('.--.-.'), findsOneWidget);

    await tester.ensureVisible(find.text('Play Morse Audio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play Morse Audio'));
    await tester.pumpAndSettle();

    expect(fakeBackend.playCount, 1);
  });

  testWidgets('Encode tab plays encoded message and toggles Play/Stop',
      (WidgetTester tester) async {
    await sl.reset();
    final completer = Completer<void>();
    int waitCount = 0;
    final controlledService = MorseAudioService(
      backend: fakeBackend,
      wait: (_) async {
        waitCount++;
        if (waitCount == 2) {
          await completer.future;
        }
      },
    );
    sl.registerSingleton<MorseAudioService>(controlledService);

    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Encode'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'SOS');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();

    expect(find.text('... --- ...'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();

    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.stop_rounded));
    completer.complete();
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
  });

  testWidgets('Decode tab dit/dah buttons insert symbols and play tones',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Decode'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('.'));
    await tester.pump();
    await tester.tap(find.text('-'));
    await tester.pump();

    final field = tester.widget<TextFormField>(find.byType(TextFormField));
    expect(field.controller?.text, '.-');
    expect(fakeBackend.playCount, 2);

    await tester.tap(find.text('Play'));
    await tester.pump();
    expect(fakeBackend.playCount, 3);
  });
}
