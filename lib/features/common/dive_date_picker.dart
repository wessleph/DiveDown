import 'package:flutter/material.dart';

/// Opens Material's date picker without letting an open or dismissing keyboard
/// crush the calendar rows on Android or iOS.
///
/// When a form's [TextField] had focus right before tapping a date button,
/// stale or animating bottom `viewInsets` shrink the 568 dp calendar dialog so
/// every day row clips vertically. We unfocus first and strip bottom viewInsets
/// while the dialog is in calendar mode, restoring them if the diver switches
/// to keyboard text input (pencil icon).
Future<DateTime?> showDiveDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) async {
  FocusManager.instance.primaryFocus?.unfocus();
  final clampedInitial = initialDate.isBefore(firstDate)
      ? firstDate
      : (initialDate.isAfter(lastDate) ? lastDate : initialDate);
  final mode = ValueNotifier<DatePickerEntryMode>(DatePickerEntryMode.calendar);
  try {
    return await showDatePicker(
      context: context,
      initialDate: clampedInitial,
      firstDate: firstDate,
      lastDate: lastDate,
      onDatePickerModeChange: (next) => mode.value = next,
      builder: (context, child) => ValueListenableBuilder<DatePickerEntryMode>(
        valueListenable: mode,
        builder: (context, entryMode, _) {
          final isCalendar =
              entryMode == DatePickerEntryMode.calendar ||
              entryMode == DatePickerEntryMode.calendarOnly;
          if (!isCalendar) return child!;
          return MediaQuery.removeViewInsets(
            context: context,
            removeBottom: true,
            child: child!,
          );
        },
      ),
    );
  } finally {
    mode.dispose();
  }
}

/// Opens Material's time picker cleanly without stale keyboard bottom insets
/// crushing the clock dial on Android or iOS.
Future<TimeOfDay?> showDiveTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
}) async {
  FocusManager.instance.primaryFocus?.unfocus();
  final mode = ValueNotifier<TimePickerEntryMode>(TimePickerEntryMode.dial);
  try {
    return await showTimePicker(
      context: context,
      initialTime: initialTime,
      onEntryModeChanged: (next) => mode.value = next,
      builder: (context, child) => ValueListenableBuilder<TimePickerEntryMode>(
        valueListenable: mode,
        builder: (context, entryMode, _) {
          final isDial =
              entryMode == TimePickerEntryMode.dial ||
              entryMode == TimePickerEntryMode.dialOnly;
          if (!isDial) return child!;
          return MediaQuery.removeViewInsets(
            context: context,
            removeBottom: true,
            child: child!,
          );
        },
      ),
    );
  } finally {
    mode.dispose();
  }
}
