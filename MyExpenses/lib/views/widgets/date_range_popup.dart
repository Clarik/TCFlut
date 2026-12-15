import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'formatting.dart';

/// Asks for a date range in a popup over the screen, starting at
/// [initial]. Null when the user closes it or taps outside.
///
/// Flutter shows its range calendar as a full page on a phone. Here it
/// gets the size of a card, centered, so the screen stays in view and a
/// tap outside closes it.
Future<DateTimeRange?> showDateRangePopup(
  BuildContext context, {
  required DateTimeRange initial,
}) {
  final limits = pickerLimits([initial.start, initial.end]);
  return showDateRangePicker(
    context: context,
    firstDate: limits.first,
    lastDate: limits.last,
    initialDateRange: initial,
    barrierDismissible: true,
    builder: (context, child) => LayoutBuilder(
      builder: (context, box) => Center(
        child: SizedBox(
          width: math.min(400, box.maxWidth - 24),
          height: math.min(600, box.maxHeight - 48),
          child: ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(20)),
            child: child,
          ),
        ),
      ),
    ),
  );
}
