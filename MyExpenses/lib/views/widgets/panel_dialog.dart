import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n.dart';

/// Opens [panel], a view that builds a [PanelDialog], over the current
/// screen. A tap outside, Back, or its close button closes it.
///
/// The popup gets its own place for messages, above the whole view, so a
/// message the view shows (with its own context) lands inside the popup.
Future<void> showPanel(BuildContext context, Widget panel) => showDialog<void>(
  context: context,
  builder: (_) => _PanelMessenger(child: panel),
);

/// The popup's own ScaffoldMessenger. It also counts the messages it
/// shows, so the popup can grow to make room for one at its bottom instead
/// of covering the buttons there.
class _PanelMessenger extends ScaffoldMessenger {
  const _PanelMessenger({required super.child});

  @override
  ScaffoldMessengerState createState() => _PanelMessengerState();
}

class _PanelMessengerState extends ScaffoldMessengerState {
  /// Messages shown or waiting.
  final showing = ValueNotifier<int>(0);

  @override
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showSnackBar(
    SnackBar snackBar, {
    AnimationStyle? snackBarAnimationStyle,
  }) {
    final controller = super.showSnackBar(
      snackBar,
      snackBarAnimationStyle: snackBarAnimationStyle,
    );
    showing.value++;
    controller.closed.whenComplete(() {
      if (mounted) showing.value--;
    });
    return controller;
  }

  @override
  void dispose() {
    showing.dispose();
    super.dispose();
  }
}

/// Room for one message at the bottom of a popup.
const _messageRoom = 64.0;

/// A popup with a title, a close button, and a body that scrolls when it is
/// taller than the screen. It is only as tall as its content.
///
/// Opened with [showPanel], it has its own place for messages, so a message
/// with Retry or Undo shows inside the popup, where it can be tapped.
class PanelDialog extends StatefulWidget {
  const PanelDialog({
    super.key,
    required this.title,
    required this.children,
    this.action,
  });

  final String title;

  /// The content, top to bottom.
  final List<Widget> children;

  /// A button at the bottom right, such as "New category".
  final Widget? action;

  @override
  State<PanelDialog> createState() => _PanelDialogState();
}

class _PanelDialogState extends State<PanelDialog> {
  double _header = 0;
  double _body = 0;
  double _action = 0;
  bool _measured = false;

  void _update(void Function() change) {
    if (!mounted) return;
    setState(() {
      change();
      _measured = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).height;
    final maxHeight = math.max(240.0, math.min(screen - 48, 720.0));
    final messages = context
        .findAncestorStateOfType<_PanelMessengerState>()
        ?.showing;
    return ValueListenableBuilder<int>(
      valueListenable: messages ?? ValueNotifier(0),
      builder: (context, count, _) {
        final room = count > 0 ? _messageRoom : 0.0;
        final height = _measured
            ? math.min(maxHeight, _header + _body + _action + room)
            : maxHeight;
        return _build(context, height, room);
      },
    );
  }

  Widget _build(BuildContext context, double height, double room) {
    final theme = Theme.of(context);
    final action = widget.action;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          height: height,
          // Shows the messages of the popup's ScaffoldMessenger.
          child: Scaffold(
            backgroundColor: Colors.transparent,
            // The popup already moves up for the keyboard.
            resizeToAvoidBottomInset: false,
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Measure(
                  onHeight: (h) => _update(() => _header = h),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 12, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.title,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          key: const Key('close-panel'),
                          tooltip: context.l10n.close,
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: _Measure(
                      onHeight: (h) => _update(() => _body = h),
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: action == null ? 16 : 0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: widget.children,
                        ),
                      ),
                    ),
                  ),
                ),
                if (action != null)
                  _Measure(
                    onHeight: (h) => _update(() => _action = h),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: action,
                      ),
                    ),
                  ),
                // Under the message while one shows.
                SizedBox(height: room),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Reports its child's height after each layout that changes it.
class _Measure extends SingleChildRenderObjectWidget {
  const _Measure({required this.onHeight, required super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasure(onHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderMeasure renderObject) {
    renderObject.onHeight = onHeight;
  }
}

class _RenderMeasure extends RenderProxyBox {
  _RenderMeasure(this.onHeight);

  ValueChanged<double> onHeight;
  double? _last;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height == _last) return;
    _last = height;
    // Not during layout: the popup's size changes on the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(height));
  }
}
