import 'dart:async';

import 'package:flutter/material.dart';
import 'package:khurapati_ideas/core/audio/morse_audio_service.dart';
import 'package:khurapati_ideas/core/di/get_it_setup.dart';
import 'package:khurapati_ideas/feature/learn/pages/learning_page.dart';

class AllLearningPage extends StatelessWidget {
  final String title;
  final LearningType type;

  const AllLearningPage({super.key, required this.title, required this.type});

  @override
  Widget build(BuildContext context) {
    final ts = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.deepPurple.shade100,
        title: Text("$title",
            style: ts.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
      ),
      body: Container(
        margin: EdgeInsets.only(top: 20, left: 20, right: 10),
        child: Column(
          children: [
            Text(
              get1LineDescription(type),
              style: ts.bodySmall,
            ),
            SizedBox(height: 10),
            if (type == LearningType.Alphabet)
              Expanded(
                child: GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.06,
                        crossAxisSpacing: 10,
                        crossAxisCount: 4),
                    itemCount: morseCodeDataAlphabet.length,
                    itemBuilder: (ctx, index) {
                      var data = morseCodeDataAlphabet[index];
                      return LetterHead(data["letter"] as String, ctx, type);
                    }),
              ),
            if (type == LearningType.Number)
              Expanded(
                child: GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.06,
                        crossAxisSpacing: 10,
                        crossAxisCount: 4),
                    itemCount: morseCodeDataNumbers.length,
                    itemBuilder: (ctx, index) {
                      var data = morseCodeDataNumbers[index];
                      return LetterHead(data["letter"] as String, ctx, type);
                    }),
              ),
            if (type == LearningType.Symbol)
              Expanded(
                child: GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.06,
                        crossAxisSpacing: 10,
                        crossAxisCount: 4),
                    itemCount: morseCodeDataSymbols.length,
                    itemBuilder: (ctx, index) {
                      var data = morseCodeDataSymbols[index];
                      return LetterHead(data["letter"] as String, ctx, type);
                    }),
              ),
            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget LetterHead(final String title, BuildContext ctx, LearningType type) {
    final ts = Theme.of(ctx).textTheme;
    final audioService = sl<MorseAudioService>();
    return InkWell(
      onTap: () {
        unawaited(audioService.playCharacter(title));
        Navigator.push(ctx, MaterialPageRoute(builder: (ctx) {
          return LearningPage(letter: title, type: type);
        }));
      },
      child: ValueListenableBuilder<MorsePlaybackState>(
        valueListenable: audioService.stateNotifier,
        builder: (context, state, _) {
          final isActive =
              state.isPlaying && state.activeCharacter == title.toUpperCase();
          return AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: isActive
                  ? Colors.deepPurple.shade300
                  : Colors.deepPurple.shade200,
              border: isActive
                  ? Border.all(color: Colors.deepPurple.shade700, width: 2)
                  : null,
            ),
            width: 80,
            height: 80,
            child: Hero(
              tag: title,
              child: Text(
                title,
                style: ts.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: isActive ? Colors.white : null,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
