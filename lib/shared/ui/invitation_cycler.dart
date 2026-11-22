import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/app/features/home/empty_state_phrases.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

// ── Item pool types ───────────────────────────────────────────────────────────

sealed class _InvitationItem {}

final class _PhraseItem extends _InvitationItem {
  _PhraseItem(this.text);
  final String text;
}

final class _QuoteItem extends _InvitationItem {
  _QuoteItem(this.quote);
  final Quote quote;
}

// ── InvitationCycler ──────────────────────────────────────────────────────────

/// Displays an empty-feed state that cycles through a shuffled mix of
/// [phrases] and [quotes], crossfading every [cycleDuration].
///
/// Phrases are rendered as soft centred text; quotes as a left-border
/// blockquote. Both share the same fade-and-rise transition so the swap
/// between styles feels seamless.
///
/// Because the parent passes `key: ValueKey(selectedDate)`, this widget is
/// rebuilt fresh on every ← / → navigation press, giving a new shuffle and a
/// new starting position each time.
///
/// [phrases] — invitation phrases for the current time period.
/// [quotes] — community quotes to interleave with the phrases.
/// [cycleDuration] — how long each item shows; defaults to 7 seconds.
class InvitationCycler extends StatefulWidget {
  const InvitationCycler({
    super.key,
    required this.phrases,
    required this.quotes,
    this.cycleDuration = const Duration(seconds: 15),
  });

  final List<String> phrases;
  final List<Quote> quotes;
  final Duration cycleDuration;

  @override
  State<InvitationCycler> createState() => _InvitationCyclerState();
}

class _InvitationCyclerState extends State<InvitationCycler> {
  late final List<_InvitationItem> _pool;
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _pool = [
      ...widget.phrases.map(_PhraseItem.new),
      ...widget.quotes.map(_QuoteItem.new),
    ]..shuffle(Random());

    if (_pool.length > 1) {
      _timer = Timer.periodic(widget.cycleDuration, (_) {
        if (mounted) setState(() => _index = (_index + 1) % _pool.length);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_pool.isEmpty) return const SizedBox.shrink();

    return Center(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 1200),
        transitionBuilder: (child, animation) {
          final slide = Tween<Offset>(
            begin: const Offset(0, 0.10),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut));
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: slide, child: child),
          );
        },
        child: switch (_pool[_index]) {
          _PhraseItem(:final text) => _PhraseView(
            key: ValueKey(_index),
            text: text,
          ),
          _QuoteItem(:final quote) => _QuoteView(
            key: ValueKey(_index),
            quote: quote,
          ),
        },
      ),
    );
  }
}

// ── Phrase view ───────────────────────────────────────────────────────────────

class _PhraseView extends StatelessWidget {
  const _PhraseView({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'serif',
              color: Color(0xFF797D86),
              fontSize: 16,
              height: 1.6,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Quote view ────────────────────────────────────────────────────────────────

class _QuoteView extends StatelessWidget {
  const _QuoteView({super.key, required this.quote});
  final Quote quote;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Container(
        padding: const EdgeInsets.only(left: 14),
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: Color(0xFFDFB87A), width: 2)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              quote.text,
              style: const TextStyle(
                fontFamily: 'serif',
                color: Color(0xFF3A3D42),
                fontSize: 15,
                height: 1.7,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '— ${quote.author}',
              style: const TextStyle(
                color: Color(0xFF9FA3AA),
                fontSize: 12,
                fontWeight: FontWeight.w400,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
