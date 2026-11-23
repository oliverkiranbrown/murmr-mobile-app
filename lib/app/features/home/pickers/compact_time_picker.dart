import 'package:murmr_mobile_app/app/features/home/pickers/wheel_time_picker.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Theme configuration for [TimePicker] widget appearance and behavior.
///
/// Defines default settings for time picker components including display
/// format, popover positioning, and dialog customization.
class TimePickerTheme extends ComponentThemeData {
  /// Mode for displaying the time picker (popover or dialog).
  final PromptMode? mode;

  /// Alignment of the popover relative to its anchor.
  final AlignmentGeometry? popoverAlignment;

  /// Alignment point on the anchor widget for popover positioning.
  final AlignmentGeometry? popoverAnchorAlignment;

  /// Padding inside the popover.
  final EdgeInsetsGeometry? popoverPadding;

  /// Whether to use 24-hour time format.
  final bool? use24HourFormat;

  /// Whether to show seconds picker.
  final bool? showSeconds;

  /// Custom title widget for the time picker dialog.
  final Widget? dialogTitle;

  /// Creates a [TimePickerTheme].
  const TimePickerTheme({
    this.mode,
    this.popoverAlignment,
    this.popoverAnchorAlignment,
    this.popoverPadding,
    this.use24HourFormat,
    this.showSeconds,
    this.dialogTitle,
  });

  /// Creates a copy of this theme with the given fields replaced.
  TimePickerTheme copyWith({
    ValueGetter<PromptMode?>? mode,
    ValueGetter<AlignmentGeometry?>? popoverAlignment,
    ValueGetter<AlignmentGeometry?>? popoverAnchorAlignment,
    ValueGetter<EdgeInsetsGeometry?>? popoverPadding,
    ValueGetter<bool?>? use24HourFormat,
    ValueGetter<bool?>? showSeconds,
    ValueGetter<Widget?>? dialogTitle,
  }) {
    return TimePickerTheme(
      mode: mode == null ? this.mode : mode(),
      popoverAlignment: popoverAlignment == null
          ? this.popoverAlignment
          : popoverAlignment(),
      popoverAnchorAlignment: popoverAnchorAlignment == null
          ? this.popoverAnchorAlignment
          : popoverAnchorAlignment(),
      popoverPadding: popoverPadding == null
          ? this.popoverPadding
          : popoverPadding(),
      use24HourFormat: use24HourFormat == null
          ? this.use24HourFormat
          : use24HourFormat(),
      showSeconds: showSeconds == null ? this.showSeconds : showSeconds(),
      dialogTitle: dialogTitle == null ? this.dialogTitle : dialogTitle(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TimePickerTheme &&
        other.mode == mode &&
        other.popoverAlignment == popoverAlignment &&
        other.popoverAnchorAlignment == popoverAnchorAlignment &&
        other.popoverPadding == popoverPadding &&
        other.use24HourFormat == use24HourFormat &&
        other.showSeconds == showSeconds &&
        other.dialogTitle == dialogTitle;
  }

  @override
  int get hashCode => Object.hash(
    mode,
    popoverAlignment,
    popoverAnchorAlignment,
    popoverPadding,
    use24HourFormat,
    showSeconds,
    dialogTitle,
  );
}



/// A time picker widget for selecting time values.
///
/// Provides time selection interface with hours, minutes, and optional
/// seconds in either popover or dialog mode.
class CompactTimePicker extends StatelessWidget {
  /// The currently selected time value.
  final TimeOfDay? value;

  /// Callback invoked when the selected time changes.
  final ValueChanged<TimeOfDay?>? onChanged;

  /// The display mode for the time picker (popover or dialog).
  final PromptMode mode;

  /// Placeholder widget shown when no time is selected.
  final Widget? placeholder;

  /// Alignment of the popover relative to the anchor.
  final AlignmentGeometry? popoverAlignment;

  /// Anchor alignment for the popover.
  final AlignmentGeometry? popoverAnchorAlignment;

  /// Padding inside the popover.
  final EdgeInsetsGeometry? popoverPadding;

  /// Whether to use 24-hour format.
  final bool? use24HourFormat;

  /// Whether to show seconds selection.
  final bool showSeconds;

  /// Title widget for the dialog mode.
  final Widget? dialogTitle;

  /// Whether the time picker is enabled.
  final bool? enabled;

  /// Creates a time picker.
  const CompactTimePicker({
    super.key,
    required this.value,
    this.onChanged,
    this.mode = PromptMode.dialog,
    this.placeholder,
    this.popoverAlignment,
    this.popoverAnchorAlignment,
    this.popoverPadding,
    this.use24HourFormat,
    this.showSeconds = false,
    this.dialogTitle,
    this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    final ShadcnLocalizations localizations = ShadcnLocalizations.of(context);
    final compTheme = ComponentTheme.maybeOf<TimePickerTheme>(context);
    final bool use24HourFormat =
        this.use24HourFormat ??
        compTheme?.use24HourFormat ??
        MediaQuery.of(context).alwaysUse24HourFormat;
    final bool showSeconds = compTheme?.showSeconds ?? this.showSeconds;
    return ObjectFormField(
      value: value,
      placeholder: placeholder ?? Text(localizations.placeholderTimePicker),
      onChanged: onChanged,
      builder: (context, value) {
        return Text(
          localizations.formatTimeOfDay(
            value,
            use24HourFormat: use24HourFormat,
            showSeconds: showSeconds,
          ),

          /// TODO: make this cleaner
          style: TextStyle(fontSize: 15),
        );
      },
      enabled: enabled,
      mode: compTheme?.mode ?? mode,
      dialogTitle: dialogTitle ?? compTheme?.dialogTitle,
      popoverAlignment: popoverAlignment ?? compTheme?.popoverAlignment,
      popoverAnchorAlignment:
          popoverAnchorAlignment ?? compTheme?.popoverAnchorAlignment,
      popoverPadding: popoverPadding ?? compTheme?.popoverPadding,

      /// --- REMOVED THIS FOR MURMR UI ---
      /// trailing: const Icon(Icons.access_time),
      editorBuilder: (context, handler) {
        return WheelTimePickerContent(
          initialValue: handler.value,
          use24HourFormat: use24HourFormat,
          onChanged: (value) {
            handler.value = value;
          },
        );
      },
    );
  }
}








