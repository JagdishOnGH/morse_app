import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:khurapati_ideas/core/audio/morse_audio_service.dart';
import 'package:khurapati_ideas/core/di/get_it_setup.dart';
import 'package:khurapati_ideas/feature/encode_decode/core_logic.dart';

class EncodePage extends StatefulWidget {
  EncodePage({super.key});

  @override
  State<EncodePage> createState() => _EncodePageState();
}

class _EncodePageState extends State<EncodePage>
    with AutomaticKeepAliveClientMixin {
  final List<MyMessage> messages = [];
  final TextEditingController _controller = TextEditingController();
  late ScrollController _scrollController;
  final coreLogic = EncodeDecodeCoreLogic();

  @override
  void initState() {
    _scrollController = ScrollController();
    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Widget _buildMorseOutputText(
    BuildContext context,
    String morseText,
    bool isPlayingThis,
    int? activeGroupIndex,
  ) {
    if (!isPlayingThis || activeGroupIndex == null) {
      return Text(
        textAlign: TextAlign.right,
        morseText,
        overflow: TextOverflow.ellipsis,
        maxLines: 7,
      );
    }

    final parts = RegExp(r'\S+|\s+').allMatches(morseText);
    final spans = <InlineSpan>[];
    int groupIdx = 0;

    for (final match in parts) {
      final token = match.group(0)!;
      final isMorseGroup = token.trim().isNotEmpty && token != '/';
      if (isMorseGroup) {
        final isHighlighted = groupIdx == activeGroupIndex;
        spans.add(
          TextSpan(
            text: token,
            style: isHighlighted
                ? TextStyle(
                    backgroundColor: Colors.deepPurple.shade200,
                    color: Colors.deepPurple.shade900,
                    fontWeight: FontWeight.w700,
                  )
                : null,
          ),
        );
        groupIdx++;
      } else {
        spans.add(TextSpan(text: token));
      }
    }

    return Text.rich(
      TextSpan(
        style: DefaultTextStyle.of(context).style,
        children: spans,
      ),
      textAlign: TextAlign.right,
      overflow: TextOverflow.ellipsis,
      maxLines: 7,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final audioService = sl<MorseAudioService>();
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: (messages.isEmpty)
                ? Center(
                    child: Text("Enter something to get their morse code.."),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final thisMessage = messages[index];
                      return Container(
                        width: MediaQuery.of(context).size.width - 10,
                        alignment: thisMessage.isMe
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        padding: const EdgeInsets.only(left: 10.0),
                        child: thisMessage.isMe
                            ? Container(
                                decoration: BoxDecoration(
                                  color: Colors.blueAccent.withValues(
                                    alpha: 0.3,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                margin: const EdgeInsets.only(
                                  left: 30,
                                  right: 10,
                                  top: 20,
                                ),
                                padding: const EdgeInsets.all(8),
                                child: Text(
                                  textAlign: TextAlign.right,
                                  thisMessage.message,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 5,
                                ),
                              )
                            : ValueListenableBuilder<MorsePlaybackState>(
                                valueListenable: audioService.stateNotifier,
                                builder: (context, state, _) {
                                  final playbackId = 'encode_$index';
                                  final isPlayingThis = state.isPlaying &&
                                      state.playbackId == playbackId;
                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Flexible(
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.deepPurple.withValues(
                                              alpha: 0.2,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          margin: const EdgeInsets.only(
                                            bottom: 12,
                                            top: 12,
                                            left: 10,
                                            right: 6,
                                          ),
                                          padding: const EdgeInsets.all(8),
                                          child: InkWell(
                                            onLongPress: () {
                                              Fluttertoast.showToast(
                                                msg: "Copied",
                                                gravity: ToastGravity.CENTER,
                                              );
                                              Clipboard.setData(
                                                ClipboardData(
                                                  text: thisMessage.message,
                                                ),
                                              );
                                            },
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                _buildMorseOutputText(
                                                  context,
                                                  thisMessage.message,
                                                  isPlayingThis,
                                                  state.activeMorseGroupIndex,
                                                ),
                                                if (isPlayingThis &&
                                                    state.activeCharacter !=
                                                        null)
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                      top: 4,
                                                    ),
                                                    child: Text(
                                                      'Playing: ${state.activeCharacter}',
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .labelSmall
                                                          ?.copyWith(
                                                            color: Colors
                                                                .deepPurple,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                          ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(right: 16),
                                        child: IconButton.filledTonal(
                                          tooltip: isPlayingThis
                                              ? 'Stop Morse audio'
                                              : 'Play Morse audio',
                                          style: IconButton.styleFrom(
                                            backgroundColor:
                                                Colors.deepPurple.shade100,
                                            foregroundColor: Colors.deepPurple,
                                          ),
                                          onPressed: () {
                                            if (isPlayingThis) {
                                              unawaited(audioService.stop());
                                            } else {
                                              final source =
                                                  thisMessage.sourceText;
                                              if (source != null &&
                                                  source.trim().isNotEmpty) {
                                                unawaited(
                                                  audioService.playText(
                                                    source,
                                                    playbackId: playbackId,
                                                  ),
                                                );
                                              } else {
                                                unawaited(
                                                  audioService
                                                      .playMorseSequence(
                                                    thisMessage.message,
                                                    playbackId: playbackId,
                                                  ),
                                                );
                                              }
                                            }
                                          },
                                          icon: Icon(
                                            isPlayingThis
                                                ? Icons.stop_rounded
                                                : Icons.play_arrow_rounded,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: TextFormField(
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r"""[a-zA-Z0-9.,?!\'/()&:;=+-_@$" ]"""),
                ),
              ],
              controller: _controller,
              decoration: InputDecoration(
                border: OutlineInputBorder(),
                suffixIcon: IconButton(
                  onPressed: () {
                    if (messages.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            "Long press to copy the morse code...",
                          ),
                        ),
                      );
                    }
                    if (_controller.text.isNotEmpty) {
                      final sourceText = _controller.text;
                      messages.add(
                        MyMessage(message: sourceText, isMe: true),
                      );
                      final resp = coreLogic.encodeToMorse(sourceText);
                      messages.add(
                        MyMessage(
                          message: resp,
                          isMe: false,
                          sourceText: sourceText,
                        ),
                      );
                      _controller.clear();
                      if (_scrollController.hasClients) {
                        _scrollController.animateTo(
                          _scrollController.position.maxScrollExtent,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        );
                      }
                      setState(() {});
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Please enter some text..."),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.send),
                ),
                hintText: "Type text to get morse code...",
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}

class MyMessage {
  String message;
  bool isMe;
  String? sourceText;

  MyMessage({required this.message, this.isMe = false, this.sourceText});
}
