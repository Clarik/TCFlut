import 'dart:convert';
import 'dart:io';

import 'package:my_expenses/models/entry_kind.dart';
import 'package:my_expenses/models/ledger_entry.dart';
import 'package:my_expenses/models/tracked_account.dart';
import 'package:my_expenses/repositories/local/balance_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final cases = jsonDecode(
    File('test/fixtures/balance_cases.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  group('balanceDelta', () {
    for (final c in (cases['deltas'] as List).cast<Map<String, dynamic>>()) {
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

    test('imported kinds have no rule of their own', () {
      expect(
        () => balanceDelta(EntryKind.openingBalance, 100),
        throwsArgumentError,
      );
      expect(
        () => balanceDelta(EntryKind.legacyEntry, 100),
        throwsArgumentError,
      );
    });
  });

  group('totalsFor', () {
    for (final c in (cases['balances'] as List).cast<Map<String, dynamic>>()) {
      test(c['name'] as String, () {
        final accountJson = c['account'] as Map<String, dynamic>;
        final account = TrackedAccount(
          id: accountJson['id'] as String,
          displayName: 'Test',
          kind: AccountKind.values.byName(accountJson['kind'] as String),
        );
        final entries = (c['entries'] as List)
            .cast<Map<String, dynamic>>()
            .map(_entryFromCase)
            .toList();
        final expected = c['expected'] as Map<String, dynamic>;

        final totals = totalsFor(account, entries);

        expect(
          totals.balanceMinor,
          expected['balance_minor'],
          reason: 'balance',
        );
        expect(
          totals.spendingMinor,
          expected['spending_minor'],
          reason: 'spending',
        );
        expect(
          totals.monthlySpendingMinor,
          Map<String, int>.from(expected['monthly_spending_minor'] as Map),
          reason: 'monthly spending',
        );
        expect(
          totals.undatedSpendingMinor,
          expected['undated_spending_minor'],
          reason: 'undated spending',
        );
      });
    }

    test('monthly totals are newest first', () {
      const account = TrackedAccount(
        id: 'acc-1',
        displayName: 'Test',
        kind: AccountKind.party,
      );
      final entries = [
        _entryFromCase({
          'id': 'a',
          'account_id': 'acc-1',
          'kind': 'paid_for_party',
          'amount_minor': 1,
          'occurred_on': '2026-01-05',
        }),
        _entryFromCase({
          'id': 'b',
          'account_id': 'acc-1',
          'kind': 'paid_for_party',
          'amount_minor': 1,
          'occurred_on': '2026-03-05',
        }),
      ];
      expect(totalsFor(account, entries).monthlySpendingMinor.keys, [
        '2026-03',
        '2026-01',
      ]);
    });
  });
}

LedgerEntry _entryFromCase(Map<String, dynamic> json) {
  final kind = EntryKind.fromWire(json['kind'] as String);
  final amount = json['amount_minor'] as int;
  return LedgerEntry(
    id: json['id'] as String,
    accountId: json['account_id'] as String,
    kind: kind,
    amountMinor: amount,
    balanceDeltaMinor:
        json['balance_delta_minor'] as int? ?? balanceDelta(kind, amount),
    occurredOn: json['occurred_on'] as String?,
    recordedAt: DateTime.utc(2026, 11, 26),
    recordedBy: 'user-owner',
    linkedId: json['linked_id'] as String?,
  );
}
