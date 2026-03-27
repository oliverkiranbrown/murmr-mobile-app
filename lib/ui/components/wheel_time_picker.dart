import 'package:flutter/material.dart' hide TimeOfDay;
import 'package:shadcn_flutter/shadcn_flutter.dart' show TimeOfDay;

// ---------------------------------------------------------------------------
// Constants
// ---------------------------------------------------------------------------

/// Height of each wheel item in logical pixels.
const double _kItemExtent = 48.0;

/// Number of visible items in the wheel viewport.
const int _kVisibleItems = 5;

/// Large multiplier used to make the wheel feel infinite by starting
/// the scroll position in the middle of a very long list.
const int _kMultiplier = 500;

// ---------------------------------------------------------------------------
// WheelTimePickerContent
// ---------------------------------------------------------------------------

/// An Apple-style dual scroll-wheel time picker.
///
/// Displays two side-by-side [ListWheelScrollView] columns — one for hours
/// and one for minutes — with a centred highlight band and fade gradients
/// at the top and bottom to create the iOS drum-roll aesthetic.
///
/// Calls [onChanged] immediately as the user scrolls so the parent can
/// preview the value in real time. Designed to be embedded inside a
/// shadcn [ObjectFormField] `editorBuilder` callback.
///
/// [initialValue] — the time pre-selected when the picker opens.
/// [onChanged] — called with the current [TimeOfDay] on every scroll tick.
/// [use24HourFormat] — if false, hours wrap at 12 instead of 24.
class WheelTimePickerContent extends StatefulWidget {
  /// The time pre-selected when the picker opens. Defaults to 12:00 if null.
  final TimeOfDay? initialValue;

  /// Called with the updated [TimeOfDay] every time either wheel settles on
  /// a new value.
  final ValueChanged<TimeOfDay?>? onChanged;

  /// Whether to display hours in 24-hour (0–23) or 12-hour (1–12) format.
  final bool use24HourFormat;

  /// Creates a [WheelTimePickerContent].
  ///
  /// [initialValue] — pre-selected time (defaults to 12:00).
  /// [onChanged] — receives a new [TimeOfDay] on every scroll settlement.
  /// [use24HourFormat] — true for 24-hour display; false for 12-hour.
  const WheelTimePickerContent({
    super.key,
    this.initialValue,
    this.onChanged,
    this.use24HourFormat = true,
  });

  @override
  State<WheelTimePickerContent> createState() => _WheelTimePickerContentState();
}

class _WheelTimePickerContentState extends State<WheelTimePickerContent> {
  late FixedExtentScrollController _hourCtrl;
  late FixedExtentScrollController _minuteCtrl;

  late int _hour;
  late int _minute;

  int get _hourCount => widget.use24HourFormat ? 24 : 12;

  @override
  void initState() {
    super.initState();
    final t = widget.initialValue ?? const TimeOfDay(hour: 12, minute: 0);
    _hour = t.hour;
    _minute = t.minute;

    // Start in the middle of a large list so the wheel can scroll freely
    // in both directions without reaching an end.
    _hourCtrl = FixedExtentScrollController(
      initialItem: _kMultiplier * _hourCount + _hour,
    );
    _minuteCtrl = FixedExtentScrollController(
      initialItem: _kMultiplier * 60 + _minute,
    );
  }

  @override
  void dispose() {
    _hourCtrl.dispose();
    _minuteCtrl.dispose();
    super.dispose();
  }

  void _onHourChanged(int index) {
    setState(() => _hour = index % _hourCount);
    widget.onChanged?.call(TimeOfDay(hour: _hour, minute: _minute));
  }

  void _onMinuteChanged(int index) {
    setState(() => _minute = index % 60);
    widget.onChanged?.call(TimeOfDay(hour: _hour, minute: _minute));
  }

  @override
  Widget build(BuildContext context) {
    const double height = _kItemExtent * _kVisibleItems;
    const double wheelWidth = 80.0;

    // Background colour that the fade gradients blend into. Reads from the
    // dialog's surface so it works in both light and dark themes.
    final Color surface = Theme.of(context).colorScheme.surface;

    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // ---- Selection highlight band --------------------------------
          Positioned(
            top: (height - _kItemExtent) / 2,
            left: 0,
            right: 0,
            height: _kItemExtent,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              margin: const EdgeInsets.symmetric(horizontal: 12),
            ),
          ),

          // ---- Wheels --------------------------------------------------
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Wheel(
                controller: _hourCtrl,
                itemCount: _kMultiplier * _hourCount * 2,
                onSelectedItemChanged: _onHourChanged,
                width: wheelWidth,
                labelBuilder: (index) {
                  final val = index % _hourCount;
                  return val.toString().padLeft(2, '0');
                },
                selectedIndex: _hour,
                modulus: _hourCount,
              ),

              // Separator
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  ':',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w300,
                    color: Colors.black54,
                  ),
                ),
              ),

              _Wheel(
                controller: _minuteCtrl,
                itemCount: _kMultiplier * 60 * 2,
                onSelectedItemChanged: _onMinuteChanged,
                width: wheelWidth,
                labelBuilder: (index) {
                  final val = index % 60;
                  return val.toString().padLeft(2, '0');
                },
                selectedIndex: _minute,
                modulus: 60,
              ),
            ],
          ),

          // ---- Top fade gradient (pointer-ignore so wheel stays tappable)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: _kItemExtent * 2,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [surface, surface.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          ),

          // ---- Bottom fade gradient
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: _kItemExtent * 2,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [surface, surface.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// _Wheel — a single scroll-wheel column
// ---------------------------------------------------------------------------

/// A single scrollable drum-roll wheel column used inside [WheelTimePickerContent].
///
/// Renders an infinite-feeling [ListWheelScrollView] where each item's
/// appearance is driven by whether its modulo value matches [selectedIndex].
///
/// [controller] — the [FixedExtentScrollController] controlling the wheel.
/// [itemCount] — total number of virtual items (very large for infinite feel).
/// [onSelectedItemChanged] — callback when the settled item changes.
/// [width] — the logical pixel width of the column.
/// [labelBuilder] — maps an absolute item index to its display string.
/// [selectedIndex] — the currently selected value (0-based, within [modulus]).
/// [modulus] — the cycle length (24 for hours, 60 for minutes).
class _Wheel extends StatelessWidget {
  final FixedExtentScrollController controller;
  final int itemCount;
  final ValueChanged<int> onSelectedItemChanged;
  final double width;
  final String Function(int index) labelBuilder;
  final int selectedIndex;
  final int modulus;

  const _Wheel({
    required this.controller,
    required this.itemCount,
    required this.onSelectedItemChanged,
    required this.width,
    required this.labelBuilder,
    required this.selectedIndex,
    required this.modulus,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: _kItemExtent * _kVisibleItems,
      child: ListWheelScrollView.useDelegate(
        controller: controller,
        itemExtent: _kItemExtent,
        perspective: 0.002,
        diameterRatio: 2.0,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: onSelectedItemChanged,
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: itemCount,
          builder: (context, index) {
            final val = index % modulus;
            final isSelected = val == selectedIndex;
            return Center(
              child: Text(
                labelBuilder(index),
                style: TextStyle(
                  fontFamily: 'Monospace',
                  fontSize: 22,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? Colors.black87 : Colors.black26,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
