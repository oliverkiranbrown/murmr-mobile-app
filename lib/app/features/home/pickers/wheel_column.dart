import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/app/features/home/pickers/wheel_metrics.dart';

/// A single scrollable drum-roll wheel column used inside
/// [WheelTimePickerContent].
///
/// Renders an infinite-feeling [ListWheelScrollView] where each item's
/// appearance is driven by whether its modulo value matches [selectedIndex].
class WheelColumn extends StatelessWidget {
  /// The [FixedExtentScrollController] controlling the wheel.
  final FixedExtentScrollController controller;

  /// Total number of virtual items (very large for the infinite feel).
  final int itemCount;

  /// Called when the settled item changes.
  final ValueChanged<int> onSelectedItemChanged;

  /// The logical pixel width of the column.
  final double width;

  /// Maps an absolute item index to its display string.
  final String Function(int index) labelBuilder;

  /// The currently selected value (0-based, within [modulus]).
  final int selectedIndex;

  /// The cycle length (24 for hours, 60 for minutes).
  final int modulus;

  /// Creates a [WheelColumn].
  ///
  /// [controller] — drives the wheel.
  /// [itemCount] — virtual item count for the infinite feel.
  /// [onSelectedItemChanged] — receives the settled index.
  /// [width] — column width in logical pixels.
  /// [labelBuilder] — index to label text.
  /// [selectedIndex] — current value within [modulus].
  /// [modulus] — cycle length.
  const WheelColumn({
    super.key,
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
      height: wheelItemExtent * wheelVisibleItems,
      child: ListWheelScrollView.useDelegate(
        controller: controller,
        itemExtent: wheelItemExtent,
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
