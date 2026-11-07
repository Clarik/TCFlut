/// One row of the Accounts tab: one person you track.
class TrackedAccount {
  const TrackedAccount({required this.id, required this.displayName});

  factory TrackedAccount.fromJson(Map<String, dynamic> json) => TrackedAccount(
    id: json['id'] as String,
    displayName: json['display_name'] as String,
  );

  final String id;

  /// The person's name, such as "Mom".
  final String displayName;

  Map<String, dynamic> toJson() => {'id': id, 'display_name': displayName};

  @override
  bool operator ==(Object other) =>
      other is TrackedAccount &&
      other.id == id &&
      other.displayName == displayName;

  @override
  int get hashCode => Object.hash(id, displayName);

  @override
  String toString() => 'TrackedAccount($id, $displayName)';
}
