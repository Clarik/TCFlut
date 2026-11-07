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

const ownerUserId = 'user-owner';
const memberUserId = 'user-member';
const noAccessUserId = 'user-no-access';

const testUsers = <TestUser>[
  TestUser(
    id: ownerUserId,
    email: 'owner@test.local',
    password: 'owner123',
    displayName: 'Rik',
  ),
  TestUser(
    id: memberUserId,
    email: 'member@test.local',
    password: 'member123',
    displayName: 'Sam',
  ),
  TestUser(
    id: noAccessUserId,
    email: 'noaccess@test.local',
    password: 'noaccess123',
    displayName: 'Alex',
  ),
];

/// Same shape as the `ACCOUNT_ACCESS_JSON` server secret.
/// The no-access user has a login but no entry here.
const accountAccess = <String, Map<String, Object>>{
  ownerUserId: {'role': 'owner'},
  memberUserId: {
    'role': 'member',
    'accounts': ['acc-sam'],
  },
};

/// The Accounts tab on first start.
const sampleAccounts = <Map<String, dynamic>>[
  {'id': 'personal', 'display_name': 'Personal', 'kind': 'personal'},
  {'id': 'acc-sam', 'display_name': 'Sam', 'kind': 'party'},
  {'id': 'acc-book-club', 'display_name': 'Book club', 'kind': 'party'},
];

/// The Transactions tab on first start. Amounts are in cents.
const sampleTransactions = <Map<String, dynamic>>[
  {
    'id': 'sample-1',
    'account_id': 'acc-sam',
    'kind': 'advance_to_party',
    'amount_minor': 50000,
    'balance_delta_minor': 50000,
    'occurred_on': '2026-11-02',
    'recorded_at': '2026-11-02T08:00:00.000Z',
    'recorded_by': ownerUserId,
    'category': null,
    'detail': 'Pocket money for November',
    'source_ref': null,
    'linked_id': null,
  },
  {
    'id': 'sample-2',
    'account_id': 'acc-sam',
    'kind': 'spent_from_advance',
    'amount_minor': 12000,
    'balance_delta_minor': 0,
    'occurred_on': '2026-11-05',
    'recorded_at': '2026-11-05T12:30:00.000Z',
    'recorded_by': memberUserId,
    'category': 'Food',
    'detail': 'Lunch',
    'source_ref': null,
    'linked_id': null,
  },
  {
    'id': 'sample-3',
    'account_id': 'acc-book-club',
    'kind': 'paid_for_party',
    'amount_minor': 8000,
    'balance_delta_minor': 8000,
    'occurred_on': '2026-11-10',
    'recorded_at': '2026-11-10T18:00:00.000Z',
    'recorded_by': ownerUserId,
    'category': 'Books',
    'detail': null,
    'source_ref': null,
    'linked_id': null,
  },
  {
    'id': 'sample-4',
    'account_id': 'personal',
    'kind': 'personal_expense',
    'amount_minor': 4500,
    'balance_delta_minor': 0,
    'occurred_on': '2026-11-12',
    'recorded_at': '2026-11-12T10:00:00.000Z',
    'recorded_by': ownerUserId,
    'category': 'Groceries',
    'detail': null,
    'source_ref': null,
    'linked_id': null,
  },
];
