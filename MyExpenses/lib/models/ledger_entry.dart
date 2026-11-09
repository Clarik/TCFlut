import 'entry_kind.dart';

/// One row of the Transactions tab.
///
/// Amounts are whole numbers in cents.
class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.accountId,
    required this.kind,
    required this.amountMinor,
    required this.balanceDeltaMinor,
    required this.recordedAt,
    required this.recordedBy,
    this.occurredOn,
    this.updatedAt,
    this.updatedBy,
    this.category,
    this.detail,
    this.sourceRef,
  });

  factory LedgerEntry.fromJson(Map<String, dynamic> json) => LedgerEntry(
    id: json['id'] as String,
    accountId: json['account_id'] as String,
    kind: EntryKind.fromWire(json['kind'] as String),
    amountMinor: json['amount_minor'] as int,
    balanceDeltaMinor: json['balance_delta_minor'] as int,
    occurredOn: json['occurred_on'] as String?,
    recordedAt: DateTime.parse(json['recorded_at'] as String).toUtc(),
    recordedBy: json['recorded_by'] as String,
    updatedAt: switch (json['updated_at']) {
      final String text => DateTime.parse(text).toUtc(),
      _ => null,
    },
    updatedBy: json['updated_by'] as String?,
    category: json['category'] as String?,
    detail: json['detail'] as String?,
    sourceRef: json['source_ref'] as String?,
  );

  final String id;
  final String accountId;
  final EntryKind kind;
  final int amountMinor;
  final int balanceDeltaMinor;

  /// The real date as `YYYY-MM-DD`, or null when it is not recorded.
  final String? occurredOn;

  /// When the server saved the entry, in UTC.
  final DateTime recordedAt;
  final String recordedBy;

  /// The last edit, or null when the entry was never edited.
  final DateTime? updatedAt;
  final String? updatedBy;

  /// The category name. It stays when the category is deleted.
  final String? category;
  final String? detail;
  final String? sourceRef;

  /// `YYYY-MM`, or null when the date is not recorded.
  String? get month => occurredOn?.substring(0, 7);

  /// The same entry with another category name. Used when a category is
  /// renamed; that is not an edit, so `updated_at` stays.
  LedgerEntry withCategory(String name) => LedgerEntry(
    id: id,
    accountId: accountId,
    kind: kind,
    amountMinor: amountMinor,
    balanceDeltaMinor: balanceDeltaMinor,
    occurredOn: occurredOn,
    recordedAt: recordedAt,
    recordedBy: recordedBy,
    updatedAt: updatedAt,
    updatedBy: updatedBy,
    category: name,
    detail: detail,
    sourceRef: sourceRef,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'account_id': accountId,
    'kind': kind.wireName,
    'amount_minor': amountMinor,
    'balance_delta_minor': balanceDeltaMinor,
    'occurred_on': occurredOn,
    'recorded_at': recordedAt.toUtc().toIso8601String(),
    'recorded_by': recordedBy,
    'updated_at': updatedAt?.toUtc().toIso8601String(),
    'updated_by': updatedBy,
    'category': category,
    'detail': detail,
    'source_ref': sourceRef,
  };

  @override
  bool operator ==(Object other) =>
      other is LedgerEntry &&
      other.id == id &&
      other.accountId == accountId &&
      other.kind == kind &&
      other.amountMinor == amountMinor &&
      other.balanceDeltaMinor == balanceDeltaMinor &&
      other.occurredOn == occurredOn &&
      other.recordedAt == recordedAt &&
      other.recordedBy == recordedBy &&
      other.updatedAt == updatedAt &&
      other.updatedBy == updatedBy &&
      other.category == category &&
      other.detail == detail &&
      other.sourceRef == sourceRef;

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    kind,
    amountMinor,
    balanceDeltaMinor,
    occurredOn,
    recordedAt,
    recordedBy,
    updatedAt,
    category,
    detail,
  );

  @override
  String toString() =>
      'LedgerEntry($id, $accountId, ${kind.wireName}, $amountMinor)';
}

/// True for a real calendar date written as `YYYY-MM-DD`.
bool isValidIsoDate(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) return false;
  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  final date = DateTime.utc(year, month, day);
  return date.year == year && date.month == month && date.day == day;
}

/// True for a month written as `YYYY-MM`.
bool isValidIsoMonth(String value) => isValidIsoDate('$value-01');
