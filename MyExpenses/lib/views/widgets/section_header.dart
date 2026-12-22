import 'package:material_ui/material_ui.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Keeps content readable on wide web screens.
class PageWidth extends StatelessWidget {
  const PageWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: child,
      ),
    );
  }
}

/// The usual bottom-right place, but on a wide screen it stays at the right
/// edge of the page column (720 wide, cards inset 16) instead of the far
/// corner of the window.
class PageEndFloat extends FloatingActionButtonLocation {
  const PageEndFloat();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) {
    final corner = FloatingActionButtonLocation.endFloat.getOffset(geometry);
    final width = geometry.scaffoldSize.width;
    if (width <= 720) return corner;
    final pageRight = (width + 720) / 2 - 16;
    return Offset(
      pageRight - geometry.floatingActionButtonSize.width,
      corner.dy,
    );
  }
}
