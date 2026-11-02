/// `personal` is your own spending. `party` is a person or group you track.
enum AccountKind { personal, party }

/// One row of the Accounts tab.
class TrackedAccount {
  const TrackedAccount({
    required this.id,
    required this.displayName,
    required this.kind,
  });

  factory TrackedAccount.fromJson(Map<String, dynamic> json) => TrackedAccount(
    id: json['id'] as String,
    displayName: json['display_name'] as String,
    kind: AccountKind.values.byName(json['kind'] as String),
  );

  final String id;
  final String displayName;
  final AccountKind kind;

  bool get isPersonal => kind == AccountKind.personal;

  Map<String, dynamic> toJson() => {
    'id': id,
    'display_name': displayName,
    'kind': kind.name,
  };

  @override
  bool operator ==(Object other) =>
      other is TrackedAccount &&
      other.id == id &&
      other.displayName == displayName &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(id, displayName, kind);

  @override
  String toString() => 'TrackedAccount($id, $displayName, ${kind.name})';
}
