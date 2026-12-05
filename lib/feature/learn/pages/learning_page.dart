import 'dart:async';

import 'package:flutter/material.dart';
import 'package:khurapati_ideas/core/audio/morse_audio_service.dart';
import 'package:khurapati_ideas/core/di/get_it_setup.dart';

enum LearningType { Alphabet, Number, Symbol }

String getLearningTypeString(LearningType type) {
  switch (type) {
    case LearningType.Alphabet:
      return "Alphabets";
    case LearningType.Number:
      return "Numbers";
    case LearningType.Symbol:
      return "Symbols";
  }
}

String get1LineDescription(LearningType type) {
  switch (type) {
    case LearningType.Alphabet:
      return "Learn the alphabets and their mapping to morse code. Step by step learning.";
    case LearningType.Number:
      return "Learn the numbers and their mapping to morse code. Step by step learning.";
    case LearningType.Symbol:
      return "Learn the symbols and their mapping to morse code. Step by step learning.";
  }
}

Map<String, String> getMorseCodeData(LearningType type, String letter) {
  switch (type) {
    case LearningType.Alphabet:
      return morseCodeDataAlphabet
          .firstWhere((element) => element["letter"] == letter);
    case LearningType.Number:
      return morseCodeDataNumbers
          .firstWhere((element) => element["letter"] == letter);
    case LearningType.Symbol:
      return morseCodeDataSymbols
          .firstWhere((element) => element["letter"] == letter);
  }
}

class LearningPage extends StatelessWidget {
  final LearningType type;
  final String letter;

  const LearningPage({super.key, required this.letter, required this.type});

  @override
  Widget build(BuildContext context) {
    final myData = getMorseCodeData(type, letter);
    final morsePattern = myData["morse"] as String;
    final audioService = sl<MorseAudioService>();
    final playbackId = 'learning_${getLearningTypeString(type)}_$letter';
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.deepPurple.shade100,
        title: Text("Learn Morse Code"),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
          Container(
            alignment: Alignment.center,
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.deepPurple.shade100,
            ),
            child: Hero(
              tag: getLearningTypeString(type) + letter,
              child: Text(
                myData["letter"] as String,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 100),
              ),
            ),
          ),
          SizedBox(height: 20),
          //"Morse code of A is
          Padding(
            padding: const EdgeInsets.only(left: 28.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Text("Morse Value",
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.deepPurple)),
                SizedBox(width: 40),
                Chip(
                  label: Text(myData["morse"] as String,
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: Colors.deepPurple)),
                ),
              ],
            ),
          ),
          SizedBox(height: 40),
          Padding(
            padding: const EdgeInsets.only(left: 28.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Text("Pronounced as",
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.deepPurple)),
                SizedBox(width: 40),
                Container(
                  width: 150,
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(myData["pronounced"] as String,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: Colors.deepPurple)),
                ),
              ],
            ),
          ),

          SizedBox(height: 24),
          ValueListenableBuilder<MorsePlaybackState>(
            valueListenable: audioService.stateNotifier,
            builder: (context, state, _) {
              final isPlayingThis =
                  state.isPlaying && state.playbackId == playbackId;
              return FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  if (isPlayingThis) {
                    unawaited(audioService.stop());
                  } else {
                    unawaited(
                      audioService.playPattern(
                        morsePattern,
                        characterLabel: letter.toUpperCase(),
                        playbackId: playbackId,
                      ),
                    );
                  }
                },
                icon: Icon(
                  isPlayingThis ? Icons.stop_rounded : Icons.volume_up_rounded,
                ),
                label: Text(isPlayingThis ? "Stop Audio" : "Play Morse Audio"),
              );
            },
          ),
          SizedBox(height: 24),
          Divider(),
          Text("Quizzes are coming soon..."),
          SizedBox(height: 24),
        ],
      ),
      ),
    );
  }
}

var morseCodeDataNumbers = [
  {"letter": "0", "morse": "-----", "pronounced": "dah-dah-dah-dah-dah"},
  {"letter": "1", "morse": ".----", "pronounced": "di-dah-dah-dah-dah"},
  {"letter": "2", "morse": "..---", "pronounced": "di-di-dah-dah-dah"},
  {"letter": "3", "morse": "...--", "pronounced": "di-di-di-dah-dah"},
  {"letter": "4", "morse": "....-", "pronounced": "di-di-di-di-dah"},
  {"letter": "5", "morse": ".....", "pronounced": "di-di-di-di-dit"},
  {"letter": "6", "morse": "-....", "pronounced": "dah-di-di-di-dit"},
  {"letter": "7", "morse": "--...", "pronounced": "dah-dah-di-di-dit"},
  {"letter": "8", "morse": "---..", "pronounced": "dah-dah-dah-di-dit"},
  {"letter": "9", "morse": "----.", "pronounced": "dah-dah-dah-dah-dit"}
];

var morseCodeDataSymbols = [
  {"letter": "_", "morse": "..--.-", "pronounced": "di-di-dah-dah-di-dah"},
  {"letter": "\"", "morse": ".-..-.", "pronounced": "di-dah-di-di-dah-dit"},
  {"letter": "\$", "morse": "...-..-", "pronounced": "di-di-di-dah-di-di-dah"},
  {"letter": "@", "morse": ".--.-.", "pronounced": "di-dah-dah-di-dah-dit"},
  {"letter": ".", "morse": ".-.-.-", "pronounced": "di-dah-di-dah-di-dah"},
  {"letter": ",", "morse": "--..--", "pronounced": "dah-dah-di-di-dah-dah"},
  {"letter": "?", "morse": "..--..", "pronounced": "di-di-dah-dah-di-di"},
  {"letter": "'", "morse": ".----.", "pronounced": "di-dah-dah-dah-dah-dit"},
  {"letter": "!", "morse": "-.-.--", "pronounced": "dah-di-dah-di-dah-dah"},
  {"letter": "/", "morse": "-..-.", "pronounced": "dah-di-di-dah-dit"},
  {"letter": "(", "morse": "-.--.", "pronounced": "dah-dah-di-dah-dit"},
  {"letter": ")", "morse": "-.--.-", "pronounced": "dah-dah-di-dah-dah"},
  {"letter": "&", "morse": ".-...", "pronounced": "di-dah-di-di-dit"},
  {"letter": ":", "morse": "---...", "pronounced": "dah-dah-dah-di-di-di"},
  {"letter": ";", "morse": "-.-.-.", "pronounced": "dah-di-dah-di-dah-dit"},
  {"letter": "=", "morse": "-...-", "pronounced": "dah-di-di-di-dah"},
  {"letter": "+", "morse": ".-.-.", "pronounced": "di-dah-di-dah-dit"},
  {"letter": "-", "morse": "-....-", "pronounced": "dah-di-di-di-di-dah"},
];

var morseCodeDataAlphabet = [
  {"letter": "A", "morse": ".-", "pronounced": "Di-Dah"},
  {"letter": "B", "morse": "-...", "pronounced": "Dah-Di-Di-Dit"},
  {"letter": "C", "morse": "-.-.", "pronounced": "Dah-Di-Dah-Dit"},
  {"letter": "D", "morse": "-..", "pronounced": "Dah-Di-Dit"},
  {"letter": "E", "morse": ".", "pronounced": "Dit"},
  {"letter": "F", "morse": "..-.", "pronounced": "Di-Di-Dah-Dit"},
  {"letter": "G", "morse": "--.", "pronounced": "Dah-Dah-Dit"},
  {"letter": "H", "morse": "....", "pronounced": "Di-Di-Di-Dit"},
  {"letter": "I", "morse": "..", "pronounced": "Di-Dit"},
  {"letter": "J", "morse": ".---", "pronounced": "Di-Dah-Dah-Dah"},
  {"letter": "K", "morse": "-.-", "pronounced": "Dah-Di-Dah"},
  {"letter": "L", "morse": ".-..", "pronounced": "Di-Dah-Di-Dit"},
  {"letter": "M", "morse": "--", "pronounced": "Dah-Dah"},
  {"letter": "N", "morse": "-.", "pronounced": "Dah-Dit"},
  {"letter": "O", "morse": "---", "pronounced": "Dah-Dah-Dah"},
  {"letter": "P", "morse": ".--.", "pronounced": "Di-Dah-Dah-Dit"},
  {"letter": "Q", "morse": "--.-", "pronounced": "Dah-Dah-Di-Dah"},
  {"letter": "R", "morse": ".-.", "pronounced": "Di-Dah-Dit"},
  {"letter": "S", "morse": "...", "pronounced": "Di-Di-Dit"},
  {"letter": "T", "morse": "-", "pronounced": "Dah"},
  {"letter": "U", "morse": "..-", "pronounced": "Di-Di-Dah"},
  {"letter": "V", "morse": "...-", "pronounced": "Di-Di-Di-Dah"},
  {"letter": "W", "morse": ".--", "pronounced": "Di-Dah-Dah"},
  {"letter": "X", "morse": "-..-", "pronounced": "Dah-Di-Di-Dah"},
  {"letter": "Y", "morse": "-.--", "pronounced": "Dah-Di-Dah-Dah"},
  {"letter": "Z", "morse": "--..", "pronounced": "Dah-Dah-Di-Dit"}
];
