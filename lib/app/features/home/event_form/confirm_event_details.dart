import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// The date / location / link block of the confirm-event card.
///
/// Bookended by hairlines: start and end times, then the venue and the
/// optional link, each only shown when the draft actually has one.
///
/// [event] — the draft event whose details to show.
class ConfirmEventDetails extends StatelessWidget {
  const ConfirmEventDetails({super.key, required this.event});

  final MurmrEvent event;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        children: [
          Divider(height: 1, color: Color(0xFF18191B).withValues(alpha: 0.1)),
          const SizedBox(height: 14),

          // Start time
          _DetailLine(
            icon: Icons.calendar_today_outlined,
            value: _formatDateTime(event.startDate, event.startTime),
          ),

          // End time
          if (event.hasEndTime) ...[
            const SizedBox(height: 8),
            _DetailLine(
              icon: Icons.flag_outlined,
              value: _formatDateTime(event.endDate, event.endTime),
            ),
          ],

          // Location
          if (event.location != null) ...[
            const SizedBox(height: 8),
            _DetailLine(
              icon: Icons.location_on_outlined,
              value: event.location!.displayName.split(',').first.trim(),
            ),
          ],

          // Link
          if (event.linkUrl.isNotEmpty) ...[
            const SizedBox(height: 8),
            _DetailLine(
              icon: Icons.link,
              value: event.linkLabel.isNotEmpty
                  ? event.linkLabel
                  : event.linkUrl,
            ),
          ],

          const SizedBox(height: 14),
          Divider(height: 1, color: Color(0xFF18191B).withValues(alpha: 0.1)),
        ],
      ),
    );
  }
}

/// A single icon + value line used in the confirm event detail section.
///
/// [icon] — leading icon indicating the detail type.
/// [value] — the detail text to display.
class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: const Color(0xFFE48A1B)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Color(0xFF18191B),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

String _formatDateTime(DateTime? date, shadcn.TimeOfDay? time) {
  if (date == null) return 'Not set';
  final d = '${date.day}/${date.month}/${date.year}';
  if (time == null) return d;
  final t =
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  return '$d • $t';
}
