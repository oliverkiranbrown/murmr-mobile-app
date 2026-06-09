import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/utils/empty_state_phrases.dart';

/// Displays a single [Quote] as a subtle blockquote, floating in with a
/// gentle fade-and-rise animation on first appearance.
///
/// Intended as an alternative empty state alongside [FloatingEmptyState].
///
/// [quote] — the quote and author attribution to display.
class FloatingQuote extends StatelessWidget {
  /// Creates a [FloatingQuote].
  ///
  /// [quote] must be one of the entries from [communityQuotes].
  const FloatingQuote({super.key, required this.quote});

  final Quote quote;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeOut,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 20),
          child: child,
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Container(
            padding: const EdgeInsets.only(left: 14),
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(
                  // Muted warm amber — present but not shouting.
                  color: Color(0xFFDFB87A),
                  width: 2,
                ),
              ),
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
        ),
      ),
    );
  }
}
