import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';

/// Pill badge showing "Day X of N" progress through a multi-day event.
///
/// [label] — the pre-formatted text to display, e.g. `Day 2 of 3`.
class EventCardMultiDayBadge extends StatelessWidget {
  const EventCardMultiDayBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF7B53B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF18191B),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// A tappable link row showing a link icon, display label, and external link icon.
///
/// [url] — the URL to open when tapped.
/// [label] — the display text; falls back to [url] when no label is set.
class EventCardLinkRow extends StatelessWidget {
  const EventCardLinkRow({super.key, required this.url, required this.label});

  final String url;
  final String label;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        try {
          await FlutterWebAuth2.authenticate(
            url: url,
            callbackUrlScheme: 'murmr',
          );
        } on PlatformException catch (e) {
          if (e.code == 'CANCELED') return;
          rethrow;
        }
      },
      child: Row(
        children: [
          const Icon(Icons.link, size: 16, color: Color(0xFF797D86)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFFE48A1B),
                fontSize: 13,
                decoration: TextDecoration.underline,
                decorationColor: Color(0xFFE48A1B),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Icon(Icons.open_in_new, size: 13, color: Color(0xFF797D86)),
        ],
      ),
    );
  }
}

/// Accept / Decline footer shown to invitees who have not responded yet.
///
/// [onAccept] — called when the user taps Accept.
/// [onDecline] — called when the user taps Decline.
class EventCardAcceptDecline extends StatelessWidget {
  const EventCardAcceptDecline({super.key, this.onAccept, this.onDecline});

  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(height: 1, color: Color(0xFFFBDA9D)),
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: onDecline,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Center(
                    child: Text(
                      'Decline',
                      style: TextStyle(
                        color: Color(0xFFB04040),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const VerticalDivider(width: 1, color: Color(0xFFFBDA9D)),
            Expanded(
              child: InkWell(
                onTap: onAccept,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Center(
                    child: Text(
                      'Accept',
                      style: TextStyle(
                        color: Color(0xFFE48A1B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
