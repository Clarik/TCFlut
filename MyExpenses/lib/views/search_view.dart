import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/entry_kind.dart';
import '../repositories/ledger_repository.dart';
import '../view_models/ledger_view_model.dart';
import 'entry_form_view.dart';
import 'widgets/entry_actions.dart';
import 'widgets/entry_tile.dart';
import 'widgets/l10n.dart';
import 'widgets/section_header.dart';
import 'widgets/text_limit.dart';

/// Finds entries of every person by words and filters, with the totals of
/// what it found.
class SearchView extends StatefulWidget {
  const SearchView({super.key, required this.ledger});

  final LedgerViewModel ledger;

  @override
  State<SearchView> createState() => _SearchViewState();
}

/// Dropdown values. A named category is `c:<name>`.
const _any = '';
const _noCategory = 'none';
const _deletedCategory = 'deleted';
const _namedPrefix = 'c:';

/// Marks "leave this filter as it is" in [_SearchViewState._change].
const _keep = Object();

class _SearchViewState extends State<SearchView> {
  late final _text = TextEditingController(text: _search.search.text);

  SearchViewModel get _search => widget.ledger.search;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _search.open();
      // For the category filter.
      widget.ledger.loadCategories();
    });
  }

  @override
  void dispose() {
    _search.close();
    _text.dispose();
    super.dispose();
  }

  void _change({
    Object? text = _keep,
    Object? accountId = _keep,
    Object? category = _keep,
    Object? kind = _keep,
    Object? range = _keep,
  }) {
    final now = _search.search;
    final DateRange? oldRange = now.from == null
        ? null
        : (from: now.from!, to: now.to!);
    final newRange = range == _keep ? oldRange : range as DateRange?;
    _search.setSearch(
      EntrySearch(
        text: text == _keep ? now.text : text! as String,
        accountId: accountId == _keep ? now.accountId : accountId as String?,
        category: category == _keep
            ? now.category
            : category as CategoryFilter?,
        kind: kind == _keep ? now.kind : kind as EntryKind?,
        from: newRange?.from,
        to: newRange?.to,
      ),
    );
  }

  void _clearAll() {
    _text.clear();
    _search.setSearch(const EntrySearch());
  }

  Future<void> _pickRange() async {
    final now = _search.search;
    final today = DateTime.now();
    final initial = now.from == null
        ? DateTimeRange(
            start: DateTime(today.year, today.month),
            end: DateTime(today.year, today.month, today.day),
          )
        : DateTimeRange(
            start: DateTime.parse(now.from!),
            end: DateTime.parse(now.to!),
          );
    final limits = pickerLimits([initial.start, initial.end]);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: limits.first,
      lastDate: limits.last,
      initialDateRange: initial,
    );
    if (picked == null) return;
    _change(range: (from: toIsoDate(picked.start), to: toIsoDate(picked.end)));
  }

  static String _categoryValue(CategoryFilter? filter) => switch (filter) {
    null => _any,
    CategoryFilter(group: CategoryGroup.none) => _noCategory,
    CategoryFilter(group: CategoryGroup.deleted) => _deletedCategory,
    CategoryFilter(:final name) => '$_namedPrefix$name',
  };

  static CategoryFilter? _categoryFilter(String value) => switch (value) {
    _any => null,
    _noCategory => const CategoryFilter.none(),
    _deletedCategory => const CategoryFilter.deleted(),
    _ => CategoryFilter.named(value.substring(_namedPrefix.length)),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ledger = widget.ledger;
    return ListenableBuilder(
      listenable: Listenable.merge([ledger, _search]),
      builder: (context, _) {
        final theme = Theme.of(context);
        final amounts = context.amounts;
        final search = _search.search;
        final result = _search.result;
        final error = _search.error;
        final people = ledger.accountList?.accounts ?? const [];
        final categories = ledger.categories ?? const <Category>[];

        // The chosen values must be in the lists, also when a category was
        // just renamed or deleted.
        final personValue = people.any((s) => s.account.id == search.accountId)
            ? search.accountId!
            : _any;
        final categoryValue = _categoryValue(search.category);
        final namedValues = {
          for (final c in categories) '$_namedPrefix${c.name}',
        };
        final kindValue = search.kind?.wireName ?? _any;
        final rangeText = search.from == null
            ? null
            : '${l10n.formatDate(search.from!)} – ${l10n.formatDate(search.to!)}';

        Widget dropdown({
          required Key key,
          required String value,
          required List<(String, String)> items,
          required ValueChanged<String> onChanged,
        }) => ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 240),
          child: DropdownButton<String>(
            key: key,
            isExpanded: true,
            isDense: true,
            value: value,
            items: [
              for (final (itemValue, label) in items)
                DropdownMenuItem(
                  value: itemValue,
                  child: Text(label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        );

        final filters = Wrap(
          spacing: 16,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            dropdown(
              key: const Key('filter-person'),
              value: personValue,
              items: [
                (_any, l10n.filterEveryone),
                for (final s in people) (s.account.id, s.account.displayName),
              ],
              onChanged: (v) => _change(accountId: v == _any ? null : v),
            ),
            dropdown(
              key: const Key('filter-category'),
              value: categoryValue,
              items: [
                (_any, l10n.filterAnyCategory),
                (_noCategory, l10n.noCategory),
                (_deletedCategory, l10n.deletedCategory),
                for (final c in categories) ('$_namedPrefix${c.name}', c.name),
                if (categoryValue.startsWith(_namedPrefix) &&
                    !namedValues.contains(categoryValue))
                  (categoryValue, categoryValue.substring(_namedPrefix.length)),
              ],
              onChanged: (v) => _change(category: _categoryFilter(v)),
            ),
            dropdown(
              key: const Key('filter-kind'),
              value: kindValue,
              items: [
                (_any, l10n.filterBothWays),
                (EntryKind.sent.wireName, l10n.filterSentOnly),
                (EntryKind.received.wireName, l10n.filterReceivedOnly),
              ],
              onChanged: (v) =>
                  _change(kind: v == _any ? null : EntryKind.fromWire(v)),
            ),
            InputChip(
              key: const Key('filter-date'),
              avatar: const Icon(Icons.date_range, size: 18),
              label: Text(
                rangeText ?? l10n.filterAnyDate,
                overflow: TextOverflow.ellipsis,
              ),
              onPressed: _pickRange,
              onDeleted: rangeText == null ? null : () => _change(range: null),
              deleteButtonTooltipMessage: l10n.filterClearDate,
            ),
            if (search.hasFilters)
              TextButton(
                key: const Key('filter-clear'),
                onPressed: _clearAll,
                child: Text(l10n.filterClearAll),
              ),
          ],
        );

        final hits = result?.hits ?? const <SearchHit>[];
        return Scaffold(
          appBar: AppBar(title: Text(l10n.searchTitle)),
          body: Column(
            children: [
              PageWidth(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        key: const Key('search-text'),
                        controller: _text,
                        inputFormatters: const [
                          Utf16LengthLimit(maxNoteLength),
                        ],
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: l10n.searchHint,
                          prefixIcon: const Icon(Icons.search),
                          border: const OutlineInputBorder(),
                          suffixIcon: search.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: l10n.searchClearText,
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _text.clear();
                                    _change(text: '');
                                  },
                                ),
                        ),
                        onChanged: (text) => _change(text: text),
                      ),
                      const SizedBox(height: 8),
                      filters,
                      const SizedBox(height: 8),
                      if (result != null)
                        Text(
                          [
                            l10n.searchCount(hits.length),
                            l10n.youSentAmount(
                              amounts.format(result.sentMinor),
                            ),
                            l10n.receivedAmount(
                              amounts.format(result.receivedMinor),
                            ),
                          ].join(' · '),
                          key: const Key('search-summary'),
                          style: theme.textTheme.bodyMedium,
                        ),
                      if (error != null)
                        Text(
                          l10n.ledgerProblem(error),
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                height: 4,
                child: _search.loading ? const LinearProgressIndicator() : null,
              ),
              Expanded(
                child: result == null
                    ? const SizedBox.shrink()
                    : hits.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(l10n.searchNoResults),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 32),
                        itemCount: hits.length,
                        itemBuilder: (context, i) {
                          final hit = hits[i];
                          return PageWidth(
                            child: EntryTile(
                              item: hit.item,
                              personName: hit.accountName,
                              onEdit: () =>
                                  openEditForm(context, ledger, hit.item.entry),
                              onRemove: () => confirmAndRemove(
                                context,
                                ledger,
                                hit.item.entry,
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
