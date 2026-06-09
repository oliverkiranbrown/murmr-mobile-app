import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Displays a rotating, softly-animated phrase from [phrases] when the home
/// feed has no events to show.
///
/// Picks a random starting phrase, then cycles through the list in shuffled
/// order every [cycleDuration], crossfading with a gentle upward float so the
/// text feels like it drifts in rather than snapping into place.
///
/// [phrases] — the candidate strings to cycle through. Must not be empty.
/// [cycleDuration] — how long each phrase is shown before fading to the next;
///   defaults to 7 seconds.
class FloatingEmptyState extends StatefulWidget {
  /// Creates a [FloatingEmptyState].
  ///
  /// [phrases] must contain at least one string; [cycleDuration] controls the
  /// rotation speed.
  const FloatingEmptyState({
    super.key,
    required this.phrases,
    this.cycleDuration = const Duration(seconds: 7),
  });

  final List<String> phrases;
  final Duration cycleDuration;

  @override
  State<FloatingEmptyState> createState() => _FloatingEmptyStateState();
}

class _FloatingEmptyStateState extends State<FloatingEmptyState> {
  late List<String> _shuffled;
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _shuffled = List.from(widget.phrases)..shuffle(Random());
    _startTimer();
  }

  @override
  void didUpdateWidget(FloatingEmptyState oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.phrases != widget.phrases) {
      _timer?.cancel();
      _shuffled = List.from(widget.phrases)..shuffle(Random());
      _index = 0;
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    if (_shuffled.length <= 1) return;
    _timer = Timer.periodic(widget.cycleDuration, (_) {
      if (mounted) {
        setState(() => _index = (_index + 1) % _shuffled.length);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_shuffled.isEmpty) return const SizedBox.shrink();

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              shadcn.BootstrapIcons.calendar2,
              size: 18,
              color: Color(0xFFCBCFD6),
            ),
            const SizedBox(height: 18),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 1200),
              transitionBuilder: (child, animation) {
                final slide =
                    Tween<Offset>(
                      begin: const Offset(0, 0.12),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(parent: animation, curve: Curves.easeOut),
                    );
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(position: slide, child: child),
                );
              },
              child: Text(
                _shuffled[_index],
                key: ValueKey(_index),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF797D86),
                  fontSize: 16,
                  height: 1.6,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
