import 'dart:async';

import 'package:flutter/material.dart';

import 'app_theme.dart';

/// A visual-only call demo. It does not request microphone access or place a call.
class ContactMdocScreen extends StatefulWidget {
  const ContactMdocScreen({super.key});

  @override
  State<ContactMdocScreen> createState() => _ContactMdocScreenState();
}

class _ContactMdocScreenState extends State<ContactMdocScreen>
    with TickerProviderStateMixin {
  late final AnimationController _ringAnimation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();
  int _dots = 0;
  late final Timer _ringTimer;

  @override
  void initState() {
    super.initState();
    _ringTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) setState(() => _dots = (_dots + 1) % 4);
    });
  }

  @override
  void dispose() {
    _ringTimer.cancel();
    _ringAnimation.dispose();
    super.dispose();
  }

  void _endCall() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final status = 'Calling${'.' * _dots}';

    return Scaffold(
      backgroundColor: MedicMikeColors.deepBlue,
      appBar: AppBar(
        backgroundColor: MedicMikeColors.deepBlue,
        foregroundColor: Colors.white,
        title: const Text('Contact M-DOC'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: Container(height: 4, color: MedicMikeColors.gold),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 40),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 210,
                      height: 210,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          ...List.generate(3, (index) {
                            return AnimatedBuilder(
                              animation: _ringAnimation,
                              builder: (context, child) {
                                final progress =
                                    (_ringAnimation.value + index / 3) % 1.0;
                                final diameter = 126 + progress * 76;
                                return Container(
                                  width: diameter,
                                  height: diameter,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: MedicMikeColors.gold.withValues(
                                        alpha: (1 - progress) * 0.65,
                                      ),
                                      width: 2.5,
                                    ),
                                  ),
                                );
                              },
                            );
                          }),
                          Container(
                            width: 126,
                            height: 126,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Colors.white, Color(0xFFEAF0F9)],
                              ),
                              border: Border.all(
                                color: MedicMikeColors.gold,
                                width: 4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: MedicMikeColors.gold.withValues(alpha: 0.24),
                                  blurRadius: 24,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.local_hospital_rounded,
                              size: 70,
                              color: MedicMikeColors.blue,
                            ),
                          ),
                          Positioned(
                            right: 26,
                            bottom: 27,
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: MedicMikeColors.gold,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: MedicMikeColors.deepBlue,
                                  width: 3,
                                ),
                              ),
                              child: const Icon(
                                Icons.call_rounded,
                                size: 19,
                                color: MedicMikeColors.deepBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                  'M-DOC',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                  status,
                  style: const TextStyle(
                    color: MedicMikeColors.gold,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                    ),
                    const SizedBox(height: 32),
                    Semantics(
                  button: true,
                  label: 'End demo call',
                  child: Material(
                    color: const Color(0xFFE53935),
                    shape: const CircleBorder(),
                    elevation: 6,
                    child: InkWell(
                      onTap: _endCall,
                      customBorder: const CircleBorder(),
                      child: const SizedBox(
                        width: 76,
                        height: 76,
                        child: Icon(
                          Icons.call_end_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                    ),
                  ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
