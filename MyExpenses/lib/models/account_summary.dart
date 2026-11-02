import 'tracked_account.dart';

/// An account with the totals the server calculated for it.
class AccountSummary {
  const AccountSummary({
    required this.account,
    required this.balanceMinor,
    required this.spendingMinor,
  });

  final TrackedAccount account;

  /// Positive: they owe the owner. Negative: the owner owes them.
  /// Always zero for the Personal account.
  final int balanceMinor;

  /// For a tracked account: expenses the owner covered and purchases made
  /// with advances. For Personal: the owner's own spending.
  final int spendingMinor;

  AccountSummary copyWith({int? balanceMinor}) => AccountSummary(
    account: account,
    balanceMinor: balanceMinor ?? this.balanceMinor,
    spendingMinor: spendingMinor,
  );
}
