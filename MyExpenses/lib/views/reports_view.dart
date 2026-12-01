import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../repositories/ledger_repository.dart';
import '../view_models/ledger_view_model.dart';
import 'widgets/balance_label.dart';
import 'widgets/charts.dart';
import 'widgets/l10n.dart';
import 'widgets/section_header.dart';

/// Totals and charts for a period, for everyone or one person.
class ReportsView extends StatefulWidget {
  const ReportsView({super.key, required this.ledger});

  final LedgerViewModel ledger;

  @override
  State<ReportsView> createState() => _ReportsViewState();
}

class _ReportsViewState extends State<ReportsView> {
  /// The person dropdown value for everyone.
  static const _everyone = '';

  ReportViewModel get _reports => widget.ledger.reports;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reports.open());
  }

  @override
  void dispose() {
    _reports.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.ledger, _reports]),
      builder: (context, _) {
        final report = _reports.report;
        final error = _reports.error;
        return Scaffold(
          appBar: AppBar(title: Text(l10n.reportsTitle)),
          body: report == null
              ? Center(
                  child: error == null
                      ? const CircularProgressIndicator()
                      : Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(l10n.ledgerProblem(error)),
                        ),
                )
              : RefreshIndicator(
                  onRefresh: _reports.load,
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 32),
                    children: [
                      SizedBox(
                        height: 4,
                        child: _reports.loading
                            ? const LinearProgressIndicator()
                            : null,
                      ),
                      PageWidth(child: _content(context, report, error)),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _content(BuildContext context, Report report, LedgerProblem? error) {
    final l10n = context.l10n;
    final amounts = context.amounts;
    final theme = Theme.of(context);
    final people = widget.ledger.accountList?.accounts ?? const [];
    final everyone = report.accountId == null;
    final personName = everyone
        ? null
        : widget.ledger.accountFor(report.accountId!)?.displayName;

    final undatedNote = report.undatedCount == 0
        ? null
        : report.from == null
        ? l10n.reportUndatedNotCharted(report.undatedCount)
        : l10n.reportUndatedLeftOut(report.undatedCount);

    String describe(int balance) {
      if (!everyone) return balanceText(l10n, amounts, balance);
      if (balance == 0) return l10n.netSettled;
      final amount = amounts.format(balance.abs());
      return balance > 0 ? l10n.netOwedToYou(amount) : l10n.netYouOwe(amount);
    }

    final categoryRows = [
      for (final t in report.categories)
        PairBarRow(
          id: 'category-${t.group.name}-${t.name ?? ''}',
          label: switch (t.group) {
            CategoryGroup.named => t.name!,
            CategoryGroup.none => l10n.noCategory,
            CategoryGroup.deleted => l10n.deletedCategory,
          },
          sentMinor: t.sentMinor,
          receivedMinor: t.receivedMinor,
        ),
    ];
    final personRows = [
      for (final t in report.people)
        PairBarRow(
          id: 'person-${t.account.id}',
          label: t.account.displayName,
          sentMinor: t.sentMinor,
          receivedMinor: t.receivedMinor,
        ),
    ];
    final noData = Text(l10n.chartNoData);
    final hint = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Wrap(
            spacing: 16,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DropdownButton<ReportPeriod>(
                key: const Key('report-period'),
                value: _reports.period,
                items: [
                  for (final period in ReportPeriod.values)
                    DropdownMenuItem(
                      value: period,
                      child: Text(_periodName(l10n, period)),
                    ),
                ],
                onChanged: (period) {
                  if (period != null) _reports.setPeriod(period);
                },
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 260),
                child: DropdownButton<String>(
                  key: const Key('report-person'),
                  isExpanded: true,
                  // A person who is not in the list (yet) shows as everyone.
                  value: people.any((s) => s.account.id == _reports.accountId)
                      ? _reports.accountId
                      : _everyone,
                  items: [
                    DropdownMenuItem(
                      value: _everyone,
                      child: Text(l10n.filterEveryone),
                    ),
                    for (final s in people)
                      DropdownMenuItem(
                        value: s.account.id,
                        child: Text(
                          s.account.displayName,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (id) =>
                      _reports.setPerson(id == _everyone ? null : id),
                ),
              ),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              l10n.ledgerProblem(error),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
        _ChartCard(
          key: const Key('report-totals'),
          title: personName ?? l10n.filterEveryone,
          children: [
            Text(
              l10n.youSentAmount(amounts.format(report.sentMinor)),
              style: theme.textTheme.titleMedium,
            ),
            Text(
              l10n.receivedAmount(amounts.format(report.receivedMinor)),
              style: theme.textTheme.titleMedium,
            ),
            if (undatedNote != null) ...[
              const SizedBox(height: 8),
              Text(undatedNote, style: hint),
            ],
          ],
        ),
        _ChartCard(
          key: const Key('chart-months'),
          title: l10n.chartByMonth,
          // A period with no dated entries has only empty months.
          children:
              report.months.every(
                (m) => m.sentMinor == 0 && m.receivedMinor == 0,
              )
              ? [noData]
              : [
                  const ChartLegend(),
                  const SizedBox(height: 4),
                  Text(l10n.chartTapBars, style: hint),
                  const SizedBox(height: 8),
                  MonthBarChart(months: report.months),
                ],
        ),
        _ChartCard(
          key: const Key('chart-categories'),
          title: l10n.byCategory,
          children: categoryRows.isEmpty
              ? [noData]
              : [const ChartLegend(), PairBarList(rows: categoryRows)],
        ),
        if (everyone)
          _ChartCard(
            key: const Key('chart-people'),
            title: l10n.chartByPerson,
            children: personRows.isEmpty
                ? [noData]
                : [const ChartLegend(), PairBarList(rows: personRows)],
          ),
        _ChartCard(
          key: const Key('chart-balance'),
          title: everyone ? l10n.chartNetBalance : l10n.chartBalance,
          children: [
            if (everyone) Text(l10n.chartNetBalanceHint, style: hint),
            if (report.balance.isEmpty)
              noData
            else ...[
              Text(l10n.chartTapLine, style: hint),
              const SizedBox(height: 8),
              BalanceLineChart(
                start: report.startBalanceMinor,
                points: report.balance,
                from: report.from,
                to: report.to,
                describe: describe,
              ),
            ],
          ],
        ),
      ],
    );
  }

  static String _periodName(AppLocalizations l10n, ReportPeriod period) =>
      switch (period) {
        ReportPeriod.lastSixMonths => l10n.periodLastSixMonths,
        ReportPeriod.lastTwelveMonths => l10n.periodLastTwelveMonths,
        ReportPeriod.thisYear => l10n.periodThisYear,
        ReportPeriod.lastYear => l10n.periodLastYear,
        ReportPeriod.allTime => l10n.periodAllTime,
      };
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}
