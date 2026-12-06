import 'package:flutter/material.dart' hide TimeOfDay;
import 'package:murmr_mobile_app/app/features/home/pickers/wheel_column.dart';
import 'package:murmr_mobile_app/app/features/home/pickers/wheel_metrics.dart';
import 'package:murmr_mobile_app/app/features/home/pickers/wheel_picker_chrome.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' show TimeOfDay;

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
      initialItem: wheelMultiplier * _hourCount + _hour,
    );
    _minuteCtrl = FixedExtentScrollController(
      initialItem: wheelMultiplier * 60 + _minute,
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
    const double height = wheelItemExtent * wheelVisibleItems;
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
          WheelSelectionBand(height: height),

          // ---- Wheels --------------------------------------------------
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              WheelColumn(
                controller: _hourCtrl,
                itemCount: wheelMultiplier * _hourCount * 2,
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

              WheelColumn(
                controller: _minuteCtrl,
                itemCount: wheelMultiplier * 60 * 2,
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

          // ---- Fade gradients (pointer-ignore so wheel stays tappable)
          WheelFadeGradient(surface: surface, fromTop: true),
          WheelFadeGradient(surface: surface, fromTop: false),
        ],
      ),
    );
  }
}

