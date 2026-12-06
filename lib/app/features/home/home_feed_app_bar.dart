import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/home_screen_widgets.dart';
import 'package:murmr_mobile_app/shared/datetime_formatter.dart';
import 'package:murmr_mobile_app/shared/providers/home_providers.dart';
import 'package:murmr_mobile_app/shared/time_view.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// App bar for the home feed: the period title, the period navigation and the
/// day/week/month switcher.
///
/// The screen owns the selected date; this widget only renders it and
/// reports navigation intent back.
class HomeFeedAppBar extends ConsumerWidget implements PreferredSizeWidget {
  /// Creates the home feed app bar.
  const HomeFeedAppBar({
    super.key,
    required this.selectedDate,
    required this.selectedTimeView,
    required this.isPastPeriod,
    required this.onPrevious,
    required this.onNext,
  });

  /// The date driving the visible period.
  final DateTime selectedDate;

  /// Day / week / month granularity of the visible period.
  final TimeView selectedTimeView;

  /// Whether the visible period is entirely in the past (dims the title).
  final bool isPastPeriod;

  /// Moves the period one step backwards.
  final VoidCallback onPrevious;

  /// Moves the period one step forwards.
  final VoidCallback onNext;

  /// Toolbar height plus the 60px view switcher in [bottom].
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 60);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppBar(
      iconTheme: isPastPeriod
          ? const IconThemeData(color: Color(0xFF9E9E9E))
          : null,
      title: GestureDetector(
        onDoubleTap: () {
          final now = DateTime.now();
          ref
              .read(dayProvider.notifier)
              .setDate(DateTime(now.year, now.month, now.day));
        },
        child: TextButton(
          onPressed: () => ref.read(timeViewProvider.notifier).cycle(),
          style: ButtonStyle(
            textStyle: WidgetStatePropertyAll(TextStyle(color: Colors.black)),
            foregroundColor: WidgetStatePropertyAll(
              isPastPeriod ? const Color(0xFF9E9E9E) : Colors.black,
            ),
          ),
          child: shadcn.Text(
            DateFormatter.homeViewDate(selectedDate, selectedTimeView, false),
            selectionColor: Colors.black,
          ).h4.mono,
        ),
      ),

      leading: IconButton(
        icon: const Icon(Icons.arrow_left),
        onPressed: onPrevious,
      ),

      actions: [
        IconButton(icon: const Icon(Icons.arrow_right), onPressed: onNext),
      ],

      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: EventViewSwitcher(isPastPeriod: isPastPeriod),
      ),
    );
  }
}
