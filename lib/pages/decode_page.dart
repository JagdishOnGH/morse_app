import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:khurapati_ideas/core/audio/morse_audio_service.dart';
import 'package:khurapati_ideas/core/di/get_it_setup.dart';

import '../feature/encode_decode/core_logic.dart';
import 'encode_page.dart';

class DecodePage extends StatefulWidget {
  DecodePage({super.key});

  @override
  State<DecodePage> createState() => _ChatUIState();
}

class _ChatUIState extends State<DecodePage>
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

  void _insertSymbol(String token) {
    final text = _controller.text;
    final selection = _controller.selection;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final updated = text.replaceRange(start, end, token);
    _controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + token.length),
    );
  }

  Widget _buildInputButton({
    required String label,
    required VoidCallback onPressed,
    String? tooltip,
  }) {
    final button = OutlinedButton(
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.deepPurple.shade50,
        foregroundColor: Colors.deepPurple.shade800,
        side: BorderSide(color: Colors.deepPurple.shade200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        minimumSize: const Size(44, 36),
      ),
      onPressed: onPressed,
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip, child: button);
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
                    child: Text("Enter morse code to get their text.."),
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
                            ? ValueListenableBuilder<MorsePlaybackState>(
                                valueListenable: audioService.stateNotifier,
                                builder: (context, state, _) {
                                  final playbackId = 'decode_msg_$index';
                                  final isPlayingThis = state.isPlaying &&
                                      state.playbackId == playbackId;
                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton.filledTonal(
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
                                            unawaited(
                                              audioService.playMorseSequence(
                                                thisMessage.message,
                                                playbackId: playbackId,
                                              ),
                                            );
                                          }
                                        },
                                        icon: Icon(
                                          isPlayingThis
                                              ? Icons.stop_rounded
                                              : Icons.play_arrow_rounded,
                                        ),
                                      ),
                                      Flexible(
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.blueAccent.withValues(
                                              alpha: 0.3,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          margin: const EdgeInsets.only(
                                            left: 6,
                                            right: 10,
                                            top: 20,
                                          ),
                                          padding: const EdgeInsets.all(8),
                                          child: Text(
                                            textAlign: TextAlign.right,
                                            thisMessage.message,
                                            maxLines: 3,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              )
                            : Container(
                                decoration: BoxDecoration(
                                  color: Colors.deepPurple.withValues(
                                    alpha: 0.2,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                margin: const EdgeInsets.only(
                                  bottom: 20,
                                  top: 20,
                                  left: 10,
                                  right: 30,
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
                                  child: Text(
                                    textAlign: TextAlign.right,
                                    thisMessage.message,
                                    maxLines: 3,
                                  ),
                                ),
                              ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildInputButton(
                    label: '.',
                    tooltip: 'Insert dit',
                    onPressed: () {
                      _insertSymbol('.');
                      unawaited(audioService.playDit());
                    },
                  ),
                  const SizedBox(width: 8),
                  _buildInputButton(
                    label: '-',
                    tooltip: 'Insert dah',
                    onPressed: () {
                      _insertSymbol('-');
                      unawaited(audioService.playDah());
                    },
                  ),
                  const SizedBox(width: 8),
                  _buildInputButton(
                    label: 'Space',
                    tooltip: 'Letter gap',
                    onPressed: () => _insertSymbol(' '),
                  ),
                  const SizedBox(width: 8),
                  _buildInputButton(
                    label: '/',
                    tooltip: 'Word gap',
                    onPressed: () => _insertSymbol(' / '),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<MorsePlaybackState>(
                    valueListenable: audioService.stateNotifier,
                    builder: (context, state, _) {
                      const previewId = 'decode_preview';
                      final isPlayingPreview =
                          state.isPlaying && state.playbackId == previewId;
                      return FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.deepPurple.shade100,
                          foregroundColor: Colors.deepPurple.shade900,
                        ),
                        onPressed: () {
                          if (isPlayingPreview) {
                            unawaited(audioService.stop());
                            return;
                          }
                          final morse = _controller.text.trim();
                          if (morse.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  "Enter morse code to preview...",
                                ),
                              ),
                            );
                            return;
                          }
                          unawaited(
                            audioService.playMorseSequence(
                              morse,
                              playbackId: previewId,
                            ),
                          );
                        },
                        icon: Icon(
                          isPlayingPreview
                              ? Icons.stop_rounded
                              : Icons.play_arrow_rounded,
                        ),
                        label: Text(isPlayingPreview ? 'Stop' : 'Play'),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
            child: TextFormField(
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r"^[./\- ]+$"),
                ),
              ],
              controller: _controller,
              decoration: InputDecoration(
                border: OutlineInputBorder(),
                suffixIcon: IconButton(
                  onPressed: () {
                    if (_controller.text.isNotEmpty) {
                      messages.add(
                        MyMessage(message: _controller.text, isMe: true),
                      );
                      final resp = coreLogic.decodeMorse(_controller.text);
                      messages.add(MyMessage(message: resp, isMe: false));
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
                hintText: "Only . and - allowed / is used for space",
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
