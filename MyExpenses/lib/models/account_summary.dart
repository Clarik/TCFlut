import 'tracked_account.dart';

/// A person with the balance the server calculated.
class AccountSummary {
  const AccountSummary({required this.account, required this.balanceMinor});

  final TrackedAccount account;

  /// Positive: they owe you. Negative: you owe them. In cents.
  final int balanceMinor;

  AccountSummary copyWith({int? balanceMinor}) => AccountSummary(
    account: account,
    balanceMinor: balanceMinor ?? this.balanceMinor,
  );
}
