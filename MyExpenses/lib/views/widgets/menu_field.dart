import 'package:material_ui/material_ui.dart';

/// One choice in a [MenuField].
class MenuChoice<T> {
  const MenuChoice(this.value, this.label, {this.key, this.leading});

  final T value;
  final String label;

  /// For tests: the key of the choice's row in the open menu.
  final Key? key;

  /// A small sign before the label, in the menu and in the field.
  final Widget? leading;
}

/// A field that opens a menu of [choices] right under it.
///
/// It looks like the other fields: outlined, with its [label] on the border.
/// The menu is exactly as wide as the field, so it never sticks out of it,
/// and the current choice has a check. [trailing] sits inside the field
/// after the arrow, such as a "New person" button; tapping it does not open
/// the menu.
class MenuField<T> extends StatelessWidget {
  const MenuField({
    super.key,
    required this.value,
    required this.choices,
    required this.onSelected,
    this.label,
    this.hint,
    this.errorText,
    this.prefixIcon,
    this.trailing,
    this.shownText,
    this.shownKey,
    this.dense = false,
  });

  /// The current choice, or null for none (then [hint] shows).
  final T? value;
  final List<MenuChoice<T>> choices;

  /// Called on every choice, also when it is the current one. Null turns
  /// the field off.
  final ValueChanged<T>? onSelected;

  final String? label;
  final String? hint;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? trailing;

  /// The text in the field, when it is not the current choice's label.
  final String? shownText;

  /// For tests: the key of the text in the field.
  final Key? shownKey;

  /// A lower field, for filters. Still at least 48 tall, the smallest
  /// touch target on Android.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final enabled = onSelected != null;
    final shown =
        shownText ??
        choices.where((c) => c.value == value).map((c) => c.label).firstOrNull;
    final leading = choices
        .where((c) => c.value == value)
        .map((c) => c.leading)
        .firstOrNull;
    final muted = enabled
        ? colors.onSurfaceVariant
        : colors.onSurface.withValues(alpha: 0.38);

    return LayoutBuilder(
      builder: (context, box) => MenuAnchor(
        style: const MenuStyle(
          padding: WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 8)),
          maximumSize: WidgetStatePropertyAll(Size(double.infinity, 336)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
        ),
        alignmentOffset: const Offset(0, 4),
        menuChildren: [
          for (final choice in choices)
            MenuItemButton(
              key: choice.key,
              style: MenuItemButton.styleFrom(
                // Desktop's compact density would take 8 px off the width.
                visualDensity: VisualDensity.standard,
                minimumSize: Size(box.maxWidth, 48),
                maximumSize: Size(box.maxWidth, 48),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              leadingIcon: choice.leading,
              trailingIcon: choice.value == value
                  ? Icon(Icons.check, size: 20, color: colors.primary)
                  : null,
              onPressed: enabled ? () => onSelected!(choice.value) : null,
              child: Text(choice.label, overflow: TextOverflow.ellipsis),
            ),
        ],
        builder: (context, menu, _) {
          final arrow = Icon(
            menu.isOpen ? Icons.arrow_drop_up : Icons.arrow_drop_down,
            color: muted,
          );
          return InkWell(
            borderRadius: const BorderRadius.all(Radius.circular(10)),
            // No grey box left behind after a choice.
            focusColor: Colors.transparent,
            onTap: enabled
                ? () => menu.isOpen ? menu.close() : menu.open()
                : null,
            child: InputDecorator(
              isFocused: menu.isOpen,
              isEmpty: shown == null,
              decoration: InputDecoration(
                enabled: enabled,
                isDense: dense,
                // A dense field stays a full touch target on a phone.
                constraints: dense ? const BoxConstraints(minHeight: 48) : null,
                labelText: label,
                // Only while empty: a faded hint stays in the tree.
                hintText: shown == null ? hint : null,
                errorText: errorText,
                suffixIconConstraints: dense
                    ? const BoxConstraints(minWidth: 40, minHeight: 40)
                    : null,
                prefixIcon: prefixIcon == null
                    ? leading == null
                          ? null
                          : Center(widthFactor: 1, child: leading)
                    : Icon(prefixIcon, size: 20, color: muted),
                suffixIcon: trailing == null
                    ? arrow
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [arrow, trailing!, const SizedBox(width: 4)],
                      ),
              ),
              child: Text(
                shown ?? '',
                key: shownKey,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          );
        },
      ),
    );
  }
}
