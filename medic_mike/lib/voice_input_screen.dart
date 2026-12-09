import 'dart:async';

import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Voice input preview screen. The interaction is simulated and does not
/// request microphone permission or capture real audio.
class VoiceInputScreen extends StatefulWidget {
  const VoiceInputScreen({super.key});

  @override
  State<VoiceInputScreen> createState() => _VoiceInputScreenState();
}

class _VoiceInputScreenState extends State<VoiceInputScreen> {
  static const _sampleWords = <String>[
    'Patient',
    'is',
    'conscious,',
    'breathing',
    'rapidly.',
    'There',
    'may',
    'be',
    'an',
    'injury',
    'to',
    'the',
    'right',
    'leg.',
  ];

  bool _isListening = false;
  int _wordCount = 0;
  Timer? _transcriptionTimer;

  String get _transcript => _sampleWords.take(_wordCount).join(' ');

  void _startListening() {
    if (_isListening) return;
    setState(() {
      _isListening = true;
      if (_wordCount >= _sampleWords.length) _wordCount = 0;
    });
    _transcriptionTimer = Timer.periodic(const Duration(milliseconds: 420), (
      _,
    ) {
      if (!mounted || !_isListening) return;
      setState(() {
        if (_wordCount < _sampleWords.length) _wordCount++;
      });
    });
  }

  void _stopListening() {
    if (!_isListening) return;
    _transcriptionTimer?.cancel();
    _transcriptionTimer = null;
    setState(() => _isListening = false);
  }

  @override
  void dispose() {
    _transcriptionTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stateLabel = _isListening ? 'Listening…' : 'Hold to speak';
    final transcriptText = _transcript.isEmpty
        ? 'Speak now.'
        : _transcript;

    return Scaffold(
      backgroundColor: MedicMikeColors.background,
      appBar: AppBar(
        title: const Text(
          'Voice Input',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: Container(height: 4, color: MedicMikeColors.gold),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 46,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      Text(
                        _isListening
                            ? 'Listening to your assessment'
                            : 'Press and hold to begin',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: MedicMikeColors.deepBlue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 26),
                      GestureDetector(
                        onTapDown: (_) => _startListening(),
                        onTapUp: (_) => _stopListening(),
                        onTapCancel: _stopListening,
                        child: Semantics(
                          button: true,
                          label: 'Press and hold to simulate voice input',
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: _isListening ? 174 : 158,
                            height: _isListening ? 174 : 158,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _isListening
                                  ? MedicMikeColors.gold
                                  : Colors.white,
                              border: Border.all(
                                color: MedicMikeColors.gold,
                                width: _isListening ? 7 : 4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: MedicMikeColors.gold.withValues(
                                    alpha: _isListening ? 0.72 : 0.22,
                                  ),
                                  blurRadius: _isListening ? 40 : 18,
                                  spreadRadius: _isListening ? 8 : 2,
                                ),
                                if (_isListening)
                                  BoxShadow(
                                    color: MedicMikeColors.blue.withValues(
                                      alpha: 0.18,
                                    ),
                                    blurRadius: 56,
                                    spreadRadius: 18,
                                  ),
                              ],
                            ),
                            child: Icon(
                              Icons.mic_rounded,
                              size: _isListening ? 78 : 70,
                              color: MedicMikeColors.blue,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 150),
                        child: Row(
                          key: ValueKey(_isListening),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isListening) ...[
                              Container(
                                width: 9,
                                height: 9,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFE53935),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 9),
                            ],
                            Text(
                              stateLabel,
                              style: TextStyle(
                                color: _isListening
                                    ? MedicMikeColors.blue
                                    : MedicMikeColors.deepBlue,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  _TranscriptionPanel(
                    text: transcriptText,
                    isListening: _isListening,
                    hasTranscript: _transcript.isNotEmpty,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TranscriptionPanel extends StatelessWidget {
  const _TranscriptionPanel({
    required this.text,
    required this.isListening,
    required this.hasTranscript,
  });

  final String text;
  final bool isListening;
  final bool hasTranscript;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MedicMikeColors.border),
        boxShadow: [
          BoxShadow(
            color: MedicMikeColors.blue.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.graphic_eq_rounded,
                color: MedicMikeColors.blue,
                size: 22,
              ),
              const SizedBox(width: 9),
              Text(
                'TRANSCRIPTION',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: MedicMikeColors.deepBlue,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              if (isListening)
                const Text(
                  'LIVE',
                  style: TextStyle(
                    color: Color(0xFFB3261E),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Align(
              key: ValueKey(text),
              alignment: Alignment.centerLeft,
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: hasTranscript
                      ? MedicMikeColors.ink
                      : MedicMikeColors.ink.withValues(alpha: 0.62),
                  height: 1.45,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
