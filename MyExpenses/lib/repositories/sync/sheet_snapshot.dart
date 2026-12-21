import '../../models/category.dart';
import '../../models/entry_kind.dart';
import '../../models/ledger_entry.dart';
import '../../models/tracked_account.dart';
import '../ledger_repository.dart';
import '../local/balance_rules.dart';
import '../local/local_store.dart';
import 'sheet_sync_exception.dart';

/// All data of the app at one moment: what a push sends and a pull returns.
class SheetSnapshot {
  const SheetSnapshot({
    required this.accounts,
    required this.entries,
    required this.categories,
    required this.deleted,
    required this.deletedAccounts,
  });

  /// Reads and checks the data from the Sheet, where a person may have
  /// changed a cell by hand. Throws [SheetSyncException] at the first value
  /// that is not valid, so nothing is replaced by half-good data.
  factory SheetSnapshot.fromJson(Map<String, dynamic> json) {
    final schema = json['appSchema'];
    if (schema == null) {
      throw const SheetSyncException(SheetSyncCode.emptySheet);
    }
    final version = int.tryParse('$schema');
    if (version == null || version < LocalStore.schema) {
      throw const SheetSyncException(SheetSyncCode.unexpected);
    }
    if (version > LocalStore.schema) {
      throw const SheetSyncException(SheetSyncCode.newerData);
    }

    final names = <String>{};
    final accounts = _rows(json, 'accounts', 'Accounts', (row) {
      final account = _account(row, row.values);
      row.check(names.add(personNameKey(account.displayName)), 'display_name');
      return account;
    });
    _unique(accounts, (a) => a.id, 'Accounts');

    final deletedAccounts = _rows(
      json,
      'deletedAccounts',
      'Deleted accounts',
      (row) => DeletedAccountRecord(
        account: _account(row, row.object('account')),
        deletedAt: row.time('deleted_at'),
        deletedBy: row.text('deleted_by'),
      ),
    );
    _unique(deletedAccounts, (r) => r.accountId, 'Deleted accounts');

    final people = {
      for (final a in accounts) a.id,
      for (final r in deletedAccounts) r.accountId,
    };
    final entries = _rows(
      json,
      'transactions',
      'Transactions',
      (row) => _entry(row, row.values, people),
    );
    _unique(entries, (e) => e.id, 'Transactions');
    final deleted = _rows(
      json,
      'deleted',
      'Deleted',
      (row) => DeletedRecord(
        entry: _entry(row, row.object('entry'), people),
        deletedAt: row.time('deleted_at'),
        deletedBy: row.text('deleted_by'),
      ),
    );
    _unique(deleted, (r) => r.entryId, 'Deleted');

    final categories = _rows(
      json,
      'categories',
      'Categories',
      (row) => Category(
        name: row.text('name', max: maxCategoryLength),
        lastUsedAt: row.time('last_used_at'),
      ),
    );
    _unique(categories, (c) => c.key, 'Categories', column: 'name');

    return SheetSnapshot(
      accounts: accounts,
      entries: entries,
      categories: categories,
      deleted: deleted,
      deletedAccounts: deletedAccounts,
    );
  }

  final List<TrackedAccount> accounts;
  final List<LedgerEntry> entries;
  final List<Category> categories;
  final List<DeletedRecord> deleted;
  final List<DeletedAccountRecord> deletedAccounts;

  Map<String, dynamic> toJson() => {
    'appSchema': '${LocalStore.schema}',
    'accounts': [for (final a in accounts) a.toJson()],
    'transactions': [for (final e in entries) e.toJson()],
    'categories': [for (final c in categories) c.toJson()],
    'deleted': [for (final r in deleted) r.toJson()],
    'deletedAccounts': [for (final r in deletedAccounts) r.toJson()],
  };
}

List<T> _rows<T>(
  Map<String, dynamic> json,
  String list,
  String tab,
  T Function(_Row row) read,
) {
  final rows = json[list];
  if (rows is! List) {
    throw const SheetSyncException(SheetSyncCode.unexpected);
  }
  return [
    // Row 1 is the header.
    for (final (index, values) in rows.indexed)
      read(
        _Row(
          tab,
          index + 2,
          values is Map<String, dynamic> ? values : const {},
        ),
      ),
  ];
}

void _unique<T>(
  List<T> rows,
  String Function(T row) key,
  String tab, {
  String column = 'id',
}) {
  final seen = <String>{};
  for (final (index, row) in rows.indexed) {
    if (!seen.add(key(row))) {
      throw SheetSyncException(
        SheetSyncCode.badValue,
        tab: tab,
        row: index + 2,
        column: column,
      );
    }
  }
}

TrackedAccount _account(_Row row, Map<String, dynamic> from) => TrackedAccount(
  id: row.text('id', from: from),
  displayName: row
      .text('display_name', from: from, max: maxPersonNameLength)
      .trim(),
);

LedgerEntry _entry(_Row row, Map<String, dynamic> from, Set<String> people) {
  final accountId = row.text('account_id', from: from);
  row.check(people.contains(accountId), 'account_id');
  final kindName = row.text('kind', from: from);
  final kind = EntryKind.values
      .where((k) => k.wireName == kindName)
      .firstOrNull;
  row.check(kind != null, 'kind');
  final amount = row.integer('amount_minor', from: from);
  row.check(
    amount != null && amount > 0 && amount <= maxAmountMinor,
    'amount_minor',
  );
  final delta = row.integer('balance_delta_minor', from: from);
  row.check(delta == balanceDelta(kind!, amount!), 'balance_delta_minor');
  final occurredOn = row.maybeText('occurred_on', from: from);
  row.check(occurredOn == null || isValidIsoDate(occurredOn), 'occurred_on');
  final settlement = from['settlement'] ?? false;
  row.check(settlement is bool, 'settlement');
  return LedgerEntry(
    id: row.text('id', from: from),
    accountId: accountId,
    kind: kind,
    amountMinor: amount,
    balanceDeltaMinor: delta!,
    occurredOn: occurredOn,
    recordedAt: row.time('recorded_at', from: from),
    recordedBy: row.text('recorded_by', from: from),
    updatedAt: from['updated_at'] == null
        ? null
        : row.time('updated_at', from: from),
    updatedBy: row.maybeText('updated_by', from: from),
    category: row.maybeText('category', from: from, max: maxCategoryLength),
    detail: row.maybeText('detail', from: from, max: maxNoteLength),
    sourceRef: row.maybeText('source_ref', from: from),
    position: row.integer('position', from: from),
    settlement: settlement as bool,
  );
}

/// One row of a tab. Every check that fails names the tab, row and column.
class _Row {
  const _Row(this.tab, this.number, this.values);

  final String tab;
  final int number;
  final Map<String, dynamic> values;

  void check(bool ok, String column) {
    if (ok) return;
    throw SheetSyncException(
      SheetSyncCode.badValue,
      tab: tab,
      row: number,
      column: column,
    );
  }

  Map<String, dynamic> object(String name) => switch (values[name]) {
    final Map<String, dynamic> object => object,
    _ => const {},
  };

  String text(String column, {Map<String, dynamic>? from, int? max}) {
    final value = maybeText(column, from: from, max: max);
    check(value != null && value.trim().isNotEmpty, column);
    return value!;
  }

  String? maybeText(String column, {Map<String, dynamic>? from, int? max}) {
    final value = (from ?? values)[column];
    check(value == null || value is String, column);
    final text = value as String?;
    check(text == null || max == null || text.length <= max, column);
    return text;
  }

  /// Sheets has only one number type, so 12.0 is 12. 12.5 is refused.
  int? integer(String column, {Map<String, dynamic>? from}) {
    final value = (from ?? values)[column];
    if (value == null) return null;
    check(
      value is num && value.isFinite && value == value.truncateToDouble(),
      column,
    );
    return (value as num).toInt();
  }

  DateTime time(String column, {Map<String, dynamic>? from}) {
    final value = DateTime.tryParse(text(column, from: from));
    check(value != null, column);
    return value!.toUtc();
  }
}
