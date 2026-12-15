import 'dart:math' as math;

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import 'l10n.dart';

/// Asks for a date range in a popup over the screen, starting at
/// [initial]. Null when the user cancels or taps outside.
///
/// The month and the year at the top are buttons: the year opens a list
/// of years, then the months of that year; the month opens the 12
/// months. The days below follow. Tap the first day, then the last.
Future<DateTimeRange?> showDateRangePopup(
  BuildContext context, {
  required DateTimeRange initial,
}) {
  final limits = pickerLimits([initial.start, initial.end]);
  return showDialog<DateTimeRange>(
    context: context,
    builder: (_) =>
        _RangeDialog(initial: initial, first: limits.first, last: limits.last),
  );
}

enum _View { days, months, years }

class _RangeDialog extends StatefulWidget {
  const _RangeDialog({
    required this.initial,
    required this.first,
    required this.last,
  });

  final DateTimeRange initial;

  /// The first and last day that can be picked.
  final DateTime first;
  final DateTime last;

  @override
  State<_RangeDialog> createState() => _RangeDialogState();
}

class _RangeDialogState extends State<_RangeDialog> {
  /// The month on screen (day 1).
  late DateTime _shown = DateTime(
    widget.initial.start.year,
    widget.initial.start.month,
  );
  late DateTime? _start = DateUtils.dateOnly(widget.initial.start);
  late DateTime? _end = DateUtils.dateOnly(widget.initial.end);
  _View _view = _View.days;

  /// The height of the part that changes (days, months, years), so the
  /// popup does not jump when it switches.
  static const _bodyHeight = 308.0;

  /// The last day of the month before is still a day that can be picked.
  bool get _canGoBack =>
      !DateTime(_shown.year, _shown.month, 0).isBefore(widget.first);

  /// The first day of the next month is still a day that can be picked.
  bool get _canGoForward =>
      !DateTime(_shown.year, _shown.month + 1).isAfter(widget.last);

  void _moveMonth(int by) =>
      setState(() => _shown = DateTime(_shown.year, _shown.month + by));

  /// The first tap picks the first day, the second the last day. A day
  /// before the first one becomes the first. A third tap starts again.
  void _tapDay(DateTime day) {
    setState(() {
      final start = _start;
      if (start == null || _end != null) {
        _start = day;
        _end = null;
      } else if (day.isBefore(start)) {
        _start = day;
        _end = start;
      } else {
        _end = day;
      }
    });
  }

  void _save() {
    final start = _start;
    if (start == null) return;
    Navigator.of(context).pop(DateTimeRange(start: start, end: _end ?? start));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final start = _start;
    final end = _end;
    final chosen = start == null
        ? ''
        : end == null
        ? '${l10n.formatDate(toIsoDate(start))} – …'
        : '${l10n.formatDate(toIsoDate(start))} – '
              '${l10n.formatDate(toIsoDate(end))}';

    Widget selector({
      required Key key,
      required String label,
      required String tooltip,
      required bool open,
      required VoidCallback onTap,
    }) => Tooltip(
      message: tooltip,
      child: TextButton(
        key: key,
        style: TextButton.styleFrom(
          foregroundColor: colors.onSurface,
          backgroundColor: open ? colors.secondaryContainer : null,
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        ),
        onPressed: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: theme.textTheme.titleMedium),
            Icon(
              open ? Icons.arrow_drop_up : Icons.arrow_drop_down,
              color: colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );

    final body = switch (_view) {
      _View.days => _DayGrid(
        month: _shown,
        start: start,
        end: end,
        first: widget.first,
        last: widget.last,
        onTap: _tapDay,
      ),
      _View.months => _MonthGrid(
        year: _shown.year,
        selected: _shown.month,
        first: widget.first,
        last: widget.last,
        onTap: (month) => setState(() {
          _shown = DateTime(_shown.year, month);
          _view = _View.days;
        }),
      ),
      _View.years => _YearGrid(
        first: widget.first.year,
        last: widget.last.year,
        selected: _shown.year,
        // After the year, its months, so the month is the next choice.
        onTap: (year) => setState(() {
          _shown = _clampMonth(DateTime(year, _shown.month));
          _view = _View.months;
        }),
      ),
    };

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      child: ConstrainedBox(
        key: const Key('range-popup'),
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  l10n.rangeTitle,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  chosen,
                  key: const Key('range-chosen'),
                  style: theme.textTheme.titleLarge,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  end == null && start != null ? l10n.rangeTapLastDay : '',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton(
                    key: const Key('range-prev'),
                    tooltip: MaterialLocalizations.of(context)
                        .previousMonthTooltip,
                    icon: const Icon(Icons.chevron_left),
                    onPressed: _view == _View.days && _canGoBack
                        ? () => _moveMonth(-1)
                        : null,
                  ),
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 4,
                      children: [
                        selector(
                          key: const Key('range-month'),
                          label: DateFormat.MMMM(l10n.localeName)
                              .format(_shown),
                          tooltip: l10n.rangeChooseMonth,
                          open: _view == _View.months,
                          onTap: () => setState(
                            () => _view = _view == _View.months
                                ? _View.days
                                : _View.months,
                          ),
                        ),
                        selector(
                          key: const Key('range-year'),
                          label: '${_shown.year}',
                          tooltip: l10n.rangeChooseYear,
                          open: _view == _View.years,
                          onTap: () => setState(
                            () => _view = _view == _View.years
                                ? _View.days
                                : _View.years,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('range-next'),
                    tooltip: MaterialLocalizations.of(context).nextMonthTooltip,
                    icon: const Icon(Icons.chevron_right),
                    onPressed: _view == _View.days && _canGoForward
                        ? () => _moveMonth(1)
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              SizedBox(height: _bodyHeight, child: body),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    key: const Key('range-cancel'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.cancel),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    key: const Key('range-save'),
                    onPressed: start == null ? null : _save,
                    child: Text(l10n.save),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// [month] moved inside the limits.
  DateTime _clampMonth(DateTime month) {
    final first = DateTime(widget.first.year, widget.first.month);
    final last = DateTime(widget.last.year, widget.last.month);
    if (month.isBefore(first)) return first;
    if (month.isAfter(last)) return last;
    return month;
  }
}

/// The days of one month, weeks in rows. The chosen range has a band, its
/// first and last day a filled circle, today a ring.
class _DayGrid extends StatelessWidget {
  const _DayGrid({
    required this.month,
    required this.start,
    required this.end,
    required this.first,
    required this.last,
    required this.onTap,
  });

  final DateTime month;
  final DateTime? start;
  final DateTime? end;
  final DateTime first;
  final DateTime last;
  final ValueChanged<DateTime> onTap;

  static const _rowHeight = 44.0;

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.l10n;
    final firstWeekday = material.firstDayOfWeekIndex; // 0 = Sunday
    final offset = (month.weekday % 7 - firstWeekday + 7) % 7;
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final today = DateUtils.dateOnly(DateTime.now());
    final muted = theme.textTheme.labelMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );

    return LayoutBuilder(
      builder: (context, box) {
        final cell = box.maxWidth / 7;
        Widget dayCell(int day) {
          final date = DateTime(month.year, month.month, day);
          final enabled = !date.isBefore(first) && !date.isAfter(last);
          final isStart = start != null && DateUtils.isSameDay(date, start);
          final isEnd = end != null && DateUtils.isSameDay(date, end);
          final inBand =
              start != null &&
              end != null &&
              !date.isBefore(start!) &&
              !date.isAfter(end!) &&
              !DateUtils.isSameDay(start, end);
          final picked = isStart || isEnd;
          final textColor = !enabled
              ? colors.onSurface.withValues(alpha: 0.38)
              : picked
              ? colors.onPrimary
              : colors.onSurface;
          return SizedBox(
            width: cell,
            height: _rowHeight,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (inBand)
                  // The band runs from the middle of the first day to the
                  // middle of the last one.
                  Positioned(
                    top: 4,
                    bottom: 4,
                    left: isStart ? cell / 2 : 0,
                    right: isEnd ? cell / 2 : 0,
                    child: ColoredBox(
                      color: colors.primary.withValues(alpha: 0.12),
                    ),
                  ),
                Semantics(
                  label: l10n.formatDate(toIsoDate(date)),
                  selected: picked || inBand,
                  button: true,
                  excludeSemantics: true,
                  child: InkResponse(
                    key: Key('day-${toIsoDate(date)}'),
                    radius: 20,
                    onTap: enabled ? () => onTap(date) : null,
                    child: Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: picked ? colors.primary : null,
                        border: !picked && DateUtils.isSameDay(date, today)
                            ? Border.all(color: colors.primary)
                            : null,
                      ),
                      child: Text(
                        '$day',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: textColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          children: [
            Row(
              children: [
                for (var i = 0; i < 7; i++)
                  SizedBox(
                    width: cell,
                    height: 32,
                    child: Center(
                      child: Text(
                        material.narrowWeekdays[(firstWeekday + i) % 7],
                        style: muted,
                      ),
                    ),
                  ),
              ],
            ),
            Wrap(
              children: [
                for (var i = 0; i < offset; i++)
                  SizedBox(width: cell, height: _rowHeight),
                for (var day = 1; day <= days; day++) dayCell(day),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// The 12 months of [year], three in a row.
class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.year,
    required this.selected,
    required this.first,
    required this.last,
    required this.onTap,
  });

  final int year;
  final int selected;
  final DateTime first;
  final DateTime last;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final names = DateFormat.MMM(context.l10n.localeName);
    return LayoutBuilder(
      builder: (context, box) => Wrap(
        children: [
          for (var month = 1; month <= 12; month++)
            _Choice(
              key: Key('month-$month'),
              width: box.maxWidth / 3,
              height: 76,
              label: names.format(DateTime(year, month)),
              selected: month == selected,
              enabled:
                  !DateTime(year, month + 1, 0).isBefore(first) &&
                  !DateTime(year, month).isAfter(last),
              onTap: () => onTap(month),
            ),
        ],
      ),
    );
  }
}

/// Every year that can be picked, four in a row, scrolled to [selected].
class _YearGrid extends StatefulWidget {
  const _YearGrid({
    required this.first,
    required this.last,
    required this.selected,
    required this.onTap,
  });

  final int first;
  final int last;
  final int selected;
  final ValueChanged<int> onTap;

  @override
  State<_YearGrid> createState() => _YearGridState();
}

class _YearGridState extends State<_YearGrid> {
  static const _perRow = 4;
  static const _rowHeight = 56.0;

  late final _scroll = ScrollController(
    // The chosen year in the middle row of the five that show.
    initialScrollOffset: math.max(
      0,
      ((widget.selected - widget.first) ~/ _perRow - 2) * _rowHeight,
    ),
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        controller: _scroll,
        child: Wrap(
          children: [
            for (var year = widget.first; year <= widget.last; year++)
              _Choice(
                key: Key('year-$year'),
                width: box.maxWidth / _perRow,
                height: _rowHeight,
                label: '$year',
                selected: year == widget.selected,
                enabled: true,
                onTap: () => widget.onTap(year),
              ),
          ],
        ),
      ),
    );
  }
}

/// One month or year to pick: a rounded button, filled when chosen.
class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.width,
    required this.height,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final double width;
  final double height;
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      height: height,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: selected
            ? FilledButton(
                style: FilledButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: onTap,
                child: Text(label, maxLines: 1),
              )
            : TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: colors.onSurface,
                  padding: EdgeInsets.zero,
                ),
                onPressed: enabled ? onTap : null,
                child: Text(label, maxLines: 1),
              ),
      ),
    );
  }
}
