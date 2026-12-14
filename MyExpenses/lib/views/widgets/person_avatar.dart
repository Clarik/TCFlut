import 'package:material_ui/material_ui.dart';

/// A circle with the first letter of a person's name. Screen readers skip
/// it: the name is always next to it.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({super.key, required this.name, this.radius});

  final String name;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isEmpty
        ? '?'
        : trimmed.characters.first.toUpperCase();
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      // Quiet grey: the name and the balance next to it carry the meaning.
      child: CircleAvatar(
        radius: radius,
        backgroundColor: colors.surfaceContainerHighest,
        foregroundColor: colors.onSurfaceVariant,
        child: Text(initial),
      ),
    );
  }
}
