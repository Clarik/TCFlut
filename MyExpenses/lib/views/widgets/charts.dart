import 'dart:math' as math;

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../repositories/ledger_repository.dart';
import 'l10n.dart';

/// The colors of "you sent" and "you received" in every chart.
({Color sent, Color received}) chartColors(BuildContext context) {
  final colors = Theme.of(context).colorScheme;
  return (sent: colors.primary, received: colors.tertiary);
}

/// "■ You sent  ■ You received".
class ChartLegend extends StatelessWidget {
  const ChartLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = chartColors(context);
    final style = Theme.of(context).textTheme.bodySmall;
    Widget item(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: style),
      ],
    );
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        item(colors.sent, l10n.filterSentOnly),
        item(colors.received, l10n.filterReceivedOnly),
      ],
    );
  }
}

/// Two bars per month: what you sent and what you received. Tap a month to
/// see its amounts above the chart. Many months scroll sideways, with the
/// newest in view.
class MonthBarChart extends StatefulWidget {
  const MonthBarChart({super.key, required this.months});

  /// Oldest first.
  final List<MonthTotal> months;

  @override
  State<MonthBarChart> createState() => _MonthBarChartState();
}

class _MonthBarChartState extends State<MonthBarChart> {
  // The main chart of the reports, so the tallest.
  static const _barAreaHeight = 200.0;
  static const _minGroupWidth = 44.0;

  int? _selected;

  /// The newest month with an amount, or the newest month.
  int get _defaultIndex {
    final months = widget.months;
    for (var i = months.length - 1; i >= 0; i--) {
      if (months[i].sentMinor > 0 || months[i].receivedMinor > 0) return i;
    }
    return months.length - 1;
  }

  @override
  void didUpdateWidget(MonthBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.months;
    final now = widget.months;
    // Another period: start again from the default month.
    if (old.length != now.length ||
        (old.isNotEmpty && old.first.month != now.first.month)) {
      _selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final months = widget.months;
    if (months.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final amounts = context.amounts;
    final theme = Theme.of(context);
    final colors = chartColors(context);
    final selected = (_selected ?? _defaultIndex).clamp(0, months.length - 1);
    final shown = months[selected];
    final largest = months.fold(
      0,
      (m, t) => math.max(m, math.max(t.sentMinor, t.receivedMinor)),
    );
    final short = DateFormat('MMM', l10n.localeName);
    final small = theme.textTheme.labelSmall;

    Widget group(int i, double width) {
      final month = months[i];
      final date = DateTime.parse('${month.month}-01');
      final barWidth = math.min(14.0, (width - 14) / 2);
      Widget bar(int value, Color color) {
        var factor = largest == 0 ? 0.0 : value / largest;
        // A small amount still shows.
        if (value > 0) factor = math.max(factor, 0.02);
        return FractionallySizedBox(
          heightFactor: factor,
          child: Container(
            width: barWidth,
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(3),
              ),
            ),
          ),
        );
      }

      return SizedBox(
        width: width,
        child: InkWell(
          key: ValueKey('month-bar-${month.month}'),
          borderRadius: BorderRadius.circular(8),
          onTap: () => setState(() => _selected = i),
          child: Ink(
            decoration: BoxDecoration(
              color: i == selected
                  ? theme.colorScheme.surfaceContainerHighest
                  : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                const SizedBox(height: 4),
                SizedBox(
                  height: _barAreaHeight,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      bar(month.sentMinor, colors.sent),
                      const SizedBox(width: 2),
                      bar(month.receivedMinor, colors.received),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  short.format(date),
                  style: small,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                ),
                Text(
                  // The year under the first month and under each January.
                  i == 0 || date.month == 1 ? '${date.year}' : '',
                  style: small,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${l10n.formatMonth(shown.month)}\n'
          '${l10n.youSentAmount(amounts.format(shown.sentMinor))} · '
          '${l10n.receivedAmount(amounts.format(shown.receivedMinor))}',
          key: const Key('month-detail'),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        Text(
          // Full figures, like every other amount on the screen.
          l10n.chartScaleTop(amounts.format(largest)),
          style: small?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        LayoutBuilder(
          builder: (context, box) {
            final width = math.max(
              _minGroupWidth,
              box.maxWidth / months.length,
            );
            final row = Row(
              children: [
                for (var i = 0; i < months.length; i++) group(i, width),
              ],
            );
            if (width * months.length <= box.maxWidth) return row;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: row,
            );
          },
        ),
        Divider(height: 1, color: theme.colorScheme.outlineVariant),
      ],
    );
  }
}

/// One line of a [PairBarList].
class PairBarRow {
  const PairBarRow({
    required this.id,
    required this.label,
    required this.sentMinor,
    required this.receivedMinor,
    this.leading,
  });

  /// A small sign before the label.
  final Widget? leading;

  /// For the widget key: `bars-<id>`.
  final String id;
  final String label;
  final int sentMinor;
  final int receivedMinor;
}

/// A name with two bars under it: what you sent and what you received,
/// with the amounts; a side that is 0 is left out. Every bar uses the same
/// scale.
class PairBarList extends StatelessWidget {
  const PairBarList({super.key, required this.rows});

  final List<PairBarRow> rows;

  @override
  Widget build(BuildContext context) {
    final amounts = context.amounts;
    final theme = Theme.of(context);
    final colors = chartColors(context);
    final largest = rows.fold(
      0,
      (m, r) => math.max(m, math.max(r.sentMinor, r.receivedMinor)),
    );

    Widget line(int value, Color color) {
      var factor = largest == 0 ? 0.0 : value / largest;
      if (value > 0) factor = math.max(factor, 0.01);
      return Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: factor,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(amounts.format(value), style: theme.textTheme.bodySmall),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in rows)
          Padding(
            key: ValueKey('bars-${row.id}'),
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (row.leading != null) ...[
                      row.leading!,
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        row.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                // Only the side with an amount: a lone "0" with no bar was
                // noise. The color says which side it is.
                if (row.sentMinor > 0 || row.receivedMinor == 0)
                  line(row.sentMinor, colors.sent),
                if (row.sentMinor > 0 && row.receivedMinor > 0)
                  const SizedBox(height: 2),
                if (row.receivedMinor > 0)
                  line(row.receivedMinor, colors.received),
              ],
            ),
          ),
      ],
    );
  }
}

/// The balance as a step line: flat between days, a step on each day with
/// entries. Tap or drag to see the balance on a day.
class BalanceLineChart extends StatefulWidget {
  const BalanceLineChart({
    super.key,
    required this.start,
    required this.points,
    required this.describe,
    this.from,
    this.to,
  });

  /// The balance before the first point.
  final int start;

  /// Oldest first. Not empty.
  final List<BalancePoint> points;

  /// The text for a balance, such as "Owes you 400,000".
  final String Function(int balanceMinor) describe;

  /// The ends of the line (`YYYY-MM-DD`). Default: the first and last
  /// point.
  final String? from;
  final String? to;

  @override
  State<BalanceLineChart> createState() => _BalanceLineChartState();
}

class _BalanceLineChartState extends State<BalanceLineChart> {
  static const _height = 180.0;

  int? _selected;

  @override
  void didUpdateWidget(BalanceLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points.length != widget.points.length ||
        oldWidget.from != widget.from) {
      _selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    final l10n = context.l10n;
    final amounts = context.amounts;
    final theme = Theme.of(context);
    final selected = (_selected ?? points.length - 1).clamp(
      0,
      points.length - 1,
    );
    final first = widget.from ?? points.first.date;
    final last = widget.to ?? points.last.date;
    final values = [widget.start, for (final p in points) p.balanceMinor];
    final top = math.max(0, values.reduce(math.max));
    final bottom = math.min(0, values.reduce(math.min));
    final small = theme.textTheme.labelSmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final shown = points[selected];
    // Full figures, like every other amount on the screen. The plot starts
    // after the widest label.
    final topLabel = top == 0 ? null : amounts.format(top);
    final bottomLabel = bottom == 0 ? null : amounts.format(bottom);
    final labelWidth = [
      '0',
      ?topLabel,
      ?bottomLabel,
    ].map((text) => _textWidth(text, small)).reduce(math.max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${l10n.formatDate(shown.date)}\n'
          '${widget.describe(shown.balanceMinor)}',
          key: const Key('balance-detail'),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, box) {
            final scale = _Scale(
              left: labelWidth.ceilToDouble() + 8,
              width: box.maxWidth,
              height: _height,
              first: first,
              last: last,
              top: top,
              bottom: bottom,
            );
            void pick(Offset at) {
              var best = 0;
              var bestDistance = double.infinity;
              for (var i = 0; i < points.length; i++) {
                final d = (scale.x(points[i].date) - at.dx).abs();
                if (d < bestDistance) {
                  best = i;
                  bestDistance = d;
                }
              }
              if (best != selected) setState(() => _selected = best);
            }

            return GestureDetector(
              key: const Key('balance-chart'),
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) => pick(details.localPosition),
              onHorizontalDragUpdate: (details) => pick(details.localPosition),
              child: CustomPaint(
                size: Size(box.maxWidth, _height),
                painter: _BalancePainter(
                  scale: scale,
                  start: widget.start,
                  points: points,
                  selected: selected,
                  line: theme.colorScheme.primary,
                  grid: theme.colorScheme.outlineVariant,
                  labelStyle: small,
                  topLabel: topLabel,
                  bottomLabel: bottomLabel,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text(l10n.formatDate(first), style: small)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                l10n.formatDate(last),
                key: const Key('balance-last-date'),
                style: small,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

double _textWidth(String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  return painter.width;
}

/// Where dates and amounts go on the balance chart.
class _Scale {
  _Scale({
    required this.left,
    required this.width,
    required this.height,
    required String first,
    required String last,
    required this.top,
    required this.bottom,
  }) : _firstDay = _day(first),
       _days = math.max(1, _day(last) - _day(first));

  /// Where the plot starts: after the amount labels.
  final double left;
  static const right = 8.0;
  static const pad = 8.0;

  final double width;
  final double height;
  final int top;
  final int bottom;
  final int _firstDay;
  final int _days;

  static int _day(String isoDate) =>
      DateTime.parse('${isoDate}T00:00:00Z').millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;

  double get plotLeft => left;
  double get plotRight => width - right;

  double x(String isoDate) =>
      left + (_day(isoDate) - _firstDay) / _days * (plotRight - left);

  double y(int value) {
    final span = top == bottom ? 1 : top - bottom;
    return pad + (top - value) / span * (height - 2 * pad);
  }
}

class _BalancePainter extends CustomPainter {
  _BalancePainter({
    required this.scale,
    required this.start,
    required this.points,
    required this.selected,
    required this.line,
    required this.grid,
    required this.labelStyle,
    required this.topLabel,
    required this.bottomLabel,
  });

  final _Scale scale;
  final int start;
  final List<BalancePoint> points;
  final int selected;
  final Color line;
  final Color grid;
  final TextStyle labelStyle;
  final String? topLabel;
  final String? bottomLabel;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    void label(String text, double y) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: labelStyle),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: scale.left - 6);
      painter.paint(canvas, Offset(0, y - painter.height / 2));
    }

    // The zero line, and the highest and lowest amounts.
    final zero = scale.y(0);
    canvas.drawLine(
      Offset(scale.plotLeft, zero),
      Offset(scale.plotRight, zero),
      gridPaint,
    );
    label('0', zero);
    if (topLabel != null) label(topLabel!, scale.y(scale.top));
    if (bottomLabel != null) label(bottomLabel!, scale.y(scale.bottom));

    // Flat until a day with entries, then a step to the new balance.
    final path = Path()..moveTo(scale.plotLeft, scale.y(start));
    var previous = start;
    for (final p in points) {
      final x = scale.x(p.date);
      path
        ..lineTo(x, scale.y(previous))
        ..lineTo(x, scale.y(p.balanceMinor));
      previous = p.balanceMinor;
    }
    path.lineTo(scale.plotRight, scale.y(previous));
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Only the chosen day gets a dot and a guide line. A dot on every
    // step made the line busy; the steps already show each day.
    final at = Offset(
      scale.x(points[selected].date),
      scale.y(points[selected].balanceMinor),
    );
    canvas.drawLine(
      Offset(at.dx, _Scale.pad),
      Offset(at.dx, scale.height - _Scale.pad),
      gridPaint,
    );
    canvas.drawCircle(at, 5, Paint()..color = line);
  }

  @override
  bool shouldRepaint(_BalancePainter old) => true;
}
