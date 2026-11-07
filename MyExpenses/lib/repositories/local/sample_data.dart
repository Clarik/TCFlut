// Test data for local mode. Nothing here is a real login or a real record.

class TestUser {
  const TestUser({
    required this.id,
    required this.email,
    required this.password,
    required this.displayName,
  });

  final String id;
  final String email;
  final String password;
  final String displayName;
}

/// Same role as the `OWNER_USER_ID` server secret: the only user who may
/// use the records.
const ownerUserId = 'user-owner';

/// A login that is not the owner. The server denies it.
const otherUserId = 'user-other';

const testUsers = <TestUser>[
  TestUser(
    id: ownerUserId,
    email: 'owner@test.local',
    password: 'owner123',
    displayName: 'Rik',
  ),
  TestUser(
    id: otherUserId,
    email: 'other@test.local',
    password: 'other123',
    displayName: 'Alex',
  ),
];

/// The Accounts tab on first start: one row per person.
const sampleAccounts = <Map<String, dynamic>>[
  {'id': 'acc-mom', 'display_name': 'Mom'},
  {'id': 'acc-dad', 'display_name': 'Dad'},
  {'id': 'acc-rina', 'display_name': 'Rina'},
  {'id': 'acc-sam', 'display_name': 'Sam'},
];

/// The Categories tab on first start. Each one was last used by an entry
/// below.
const sampleCategories = <Map<String, dynamic>>[
  {'name': 'Pay back', 'last_used_at': '2026-11-20T09:00:00.000Z'},
  {'name': 'Groceries', 'last_used_at': '2026-11-10T11:00:00.000Z'},
  {'name': 'Bills', 'last_used_at': '2026-11-03T08:00:00.000Z'},
  {'name': 'Transport', 'last_used_at': '2026-10-20T07:30:00.000Z'},
];

Map<String, dynamic> _entry(
  String id,
  String accountId,
  String kind,
  int amountMinor, {
  required String on,
  required String at,
  String? category,
  String? detail,
}) => {
  'id': id,
  'account_id': accountId,
  'kind': kind,
  'amount_minor': amountMinor,
  'balance_delta_minor': kind == 'sent' ? amountMinor : -amountMinor,
  'occurred_on': on,
  'recorded_at': at,
  'recorded_by': ownerUserId,
  'updated_at': null,
  'updated_by': null,
  'category': category,
  'detail': detail,
  'source_ref': null,
};

/// The Transactions tab on first start. Amounts are in cents.
/// Mom owes you 400,000. Dad owes you 250,000. You owe Rina 200,000.
/// Sam is settled.
final sampleTransactions = <Map<String, dynamic>>[
  _entry(
    'sample-1',
    'acc-mom',
    'sent',
    50000000,
    on: '2026-11-03',
    at: '2026-11-03T08:00:00.000Z',
    category: 'Bills',
    detail: 'Electricity',
  ),
  _entry(
    'sample-2',
    'acc-mom',
    'received',
    10000000,
    on: '2026-11-15',
    at: '2026-11-15T10:00:00.000Z',
    category: 'Pay back',
  ),
  _entry(
    'sample-3',
    'acc-dad',
    'sent',
    25000000,
    on: '2026-10-20',
    at: '2026-10-20T07:30:00.000Z',
    category: 'Transport',
    detail: 'Train tickets',
  ),
  _entry(
    'sample-4',
    'acc-rina',
    'received',
    30000000,
    on: '2026-11-10',
    at: '2026-11-10T11:00:00.000Z',
    category: 'Groceries',
  ),
  _entry(
    'sample-5',
    'acc-rina',
    'sent',
    10000000,
    on: '2026-11-18',
    at: '2026-11-18T12:00:00.000Z',
    category: 'Pay back',
  ),
  _entry(
    'sample-6',
    'acc-sam',
    'sent',
    7500000,
    on: '2026-11-05',
    at: '2026-11-05T13:00:00.000Z',
    category: 'Groceries',
  ),
  _entry(
    'sample-7',
    'acc-sam',
    'received',
    7500000,
    on: '2026-11-20',
    at: '2026-11-20T09:00:00.000Z',
    category: 'Pay back',
  ),
];
