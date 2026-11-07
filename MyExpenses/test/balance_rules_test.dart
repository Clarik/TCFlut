import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/models/category.dart';
import 'package:my_expenses/models/entry_kind.dart';
import 'package:my_expenses/models/ledger_entry.dart';
import 'package:my_expenses/repositories/local/balance_rules.dart';

void main() {
  final cases = jsonDecode(
    File('test/fixtures/balance_cases.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  List<Map<String, dynamic>> group_(String name) =>
      (cases[name] as List).cast<Map<String, dynamic>>();

  group('balanceDelta', () {
    for (final c in group_('deltas')) {
      test('${c['kind']} ${c['amount_minor']}', () {
        expect(
          balanceDelta(
            EntryKind.fromWire(c['kind'] as String),
            c['amount_minor'] as int,
          ),
          c['balance_delta_minor'],
        );
      });
    }

    test('an unknown kind is refused', () {
      expect(() => EntryKind.fromWire('paid_for_party'), throwsFormatException);
    });
  });

  group('balanceOf', () {
    for (final c in group_('balances')) {
      test(c['name'] as String, () {
        expect(
          balanceOf(c['account_id'] as String, _entries(c['entries'])),
          c['expected_balance_minor'],
        );
      });
    }
  });

  group('categoryTotals', () {
    for (final c in group_('category_totals')) {
      test(c['name'] as String, () {
        final categories = [
          for (final name in (c['categories'] as List).cast<String>())
            Category(name: name, lastUsedAt: DateTime.utc(2026, 11, 1)),
        ];
        final expected = [
          for (final t in (c['expected'] as List).cast<Map<String, dynamic>>())
            CategoryTotal(
              group: CategoryGroup.values.byName(t['group'] as String),
              name: t['name'] as String?,
              sentMinor: t['sent_minor'] as int,
              receivedMinor: t['received_minor'] as int,
            ),
        ];
        expect(categoryTotals(_entries(c['entries']), categories), expected);
      });
    }
  });

  group('resolveCategory', () {
    final byKey = categoriesByKey([
      Category(name: 'Food', lastUsedAt: DateTime.utc(2026, 11, 1)),
    ]);

    test('no category', () {
      expect(resolveCategory(null, byKey), isNull);
      expect(resolveCategory('  ', byKey), isNull);
    });

    test('a name in the list shows its spelling', () {
      expect(resolveCategory('food', byKey), (name: 'Food', deleted: false));
    });

    test('a name not in the list is deleted', () {
      expect(resolveCategory('Books', byKey), (name: null, deleted: true));
    });
  });
}

List<LedgerEntry> _entries(Object? rows) => [
  for (final json in (rows as List).cast<Map<String, dynamic>>())
    _entryFromCase(json),
];

LedgerEntry _entryFromCase(Map<String, dynamic> json) {
  final kind = EntryKind.fromWire(json['kind'] as String);
  final amount = json['amount_minor'] as int;
  return LedgerEntry(
    id: json['id'] as String,
    accountId: json['account_id'] as String,
    kind: kind,
    amountMinor: amount,
    balanceDeltaMinor: balanceDelta(kind, amount),
    occurredOn: json['occurred_on'] as String?,
    recordedAt: DateTime.utc(2026, 11, 26),
    recordedBy: 'user-owner',
    category: json['category'] as String?,
  );
}
