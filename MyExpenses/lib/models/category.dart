/// One row of the Categories tab. A category is only a name.
class Category {
  const Category({required this.name, required this.lastUsedAt});

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    name: json['name'] as String,
    lastUsedAt: DateTime.parse(json['last_used_at'] as String).toUtc(),
  );

  final String name;

  /// When an entry was last saved with it, or when it was added. In UTC.
  final DateTime lastUsedAt;

  /// Names match without upper or lower case: "Food" is "food".
  String get key => categoryKey(name);

  Map<String, dynamic> toJson() => {
    'name': name,
    'last_used_at': lastUsedAt.toUtc().toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is Category && other.name == name && other.lastUsedAt == lastUsedAt;

  @override
  int get hashCode => Object.hash(name, lastUsedAt);

  @override
  String toString() => 'Category($name)';
}

/// The text two category names are compared by.
String categoryKey(String name) => name.trim().toLowerCase();

/// Which group a history total belongs to.
enum CategoryGroup {
  /// A category in the list. [CategoryTotal.name] is its name.
  named,

  /// Entries saved with no category.
  none,

  /// Entries whose category was deleted from the list.
  deleted,
}

/// What you sent and what they sent for one category, in one period.
class CategoryTotal {
  const CategoryTotal({
    required this.group,
    this.name,
    required this.sentMinor,
    required this.receivedMinor,
  });

  final CategoryGroup group;

  /// Set only for [CategoryGroup.named].
  final String? name;
  final int sentMinor;
  final int receivedMinor;

  @override
  bool operator ==(Object other) =>
      other is CategoryTotal &&
      other.group == group &&
      other.name == name &&
      other.sentMinor == sentMinor &&
      other.receivedMinor == receivedMinor;

  @override
  int get hashCode => Object.hash(group, name, sentMinor, receivedMinor);

  @override
  String toString() =>
      'CategoryTotal(${group.name}, $name, sent $sentMinor, '
      'received $receivedMinor)';
}
