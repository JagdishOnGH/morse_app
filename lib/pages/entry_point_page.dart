import 'dart:async';

import 'package:flutter/material.dart';
import 'package:khurapati_ideas/core/audio/morse_audio_service.dart';
import 'package:khurapati_ideas/core/di/get_it_setup.dart';

import '../feature/learn/pages/learn_page.dart';
import 'decode_page.dart';
import 'encode_page.dart';

class EntryPointPage extends StatefulWidget {
  const EntryPointPage({super.key});

  @override
  State<EntryPointPage> createState() => _EntryPointPageState();
}

final List<Widget> screens = [
  LearnPage(),
  EncodePage(),
  DecodePage(),
];

class _EntryPointPageState extends State<EntryPointPage> {
  int currentIndex = 0;

  @override
  void initState() {
    super.initState();
    unawaited(sl<MorseAudioService>().warmup());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        children: screens,
        index: currentIndex,
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        enableFeedback: false,
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.book),
            label: 'Learn',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.code),
            label: 'Encode',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.code_off),
            label: 'Decode',
          ),
        ],
        currentIndex: currentIndex,
        selectedItemColor: Colors.deepPurple,
        onTap: (index) {
          setState(() {
            currentIndex = index;
          });
        },
      ),
    );
  }
}
