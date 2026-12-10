import 'package:carpe_diem/core/utils/hover_intent.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Shows [popover] below [child] while the pointer hovers it, without a
/// barrier, so the page behind stays as is.
///
/// The popover stays open while the pointer is on [child], on the popover,
/// or moving through the safe triangle between them (see [isHeadingToward]).
class HoverPopover extends StatefulWidget {
  final Widget child;

  /// Builds the popover; calling `close` hides it, e.g. after an action.
  final Widget Function(BuildContext context, VoidCallback close) popover;

  const HoverPopover({required this.child, required this.popover, super.key});

  @override
  State<HoverPopover> createState() => _HoverPopoverState();
}

class _HoverPopoverState extends State<HoverPopover> {
  final _controller = OverlayPortalController();
  final GlobalKey _popoverKey = GlobalKey();
  Offset? _lastPointer;
  bool _tracking = false;

  void _show(PointerEnterEvent event) {
    if (_tracking) return;
    _tracking = true;
    _lastPointer = event.position;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    _controller.show();
  }

  void _hide() {
    _stopTracking();
    _controller.hide();
  }

  void _stopTracking() {
    if (!_tracking) return;
    _tracking = false;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
  }

  Rect? _globalRect(BuildContext? context) {
    final box = context?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  void _onPointer(PointerEvent event) {
    if (event is PointerRemovedEvent) return _hide();
    if (event is! PointerHoverEvent && event is! PointerMoveEvent) return;
    final trigger = _globalRect(context);
    final popover = _globalRect(_popoverKey.currentContext);
    // why: the popover has no size until its first layout.
    if (trigger == null || popover == null) return;

    final p = event.position;
    final from = _lastPointer ?? p;
    _lastPointer = p;
    if (trigger.contains(p) || isHeadingToward(from, p, popover)) return;
    _hide();
  }

  @override
  void dispose() {
    _stopTracking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _controller,
      // why: a CompositedTransformFollower breaks tooltips inside the popover,
      // they need their paint transform during layout.
      overlayChildBuilder: (context, info) => CustomSingleChildLayout(
        delegate: _BelowAnchor(
          MatrixUtils.transformRect(
            info.childPaintTransform,
            Offset.zero & info.childSize,
          ),
        ),
        child: KeyedSubtree(
          key: _popoverKey,
          child: widget.popover(context, _hide),
        ),
      ),
      child: MouseRegion(onEnter: _show, child: widget.child),
    );
  }
}

/// Centers the popover below [anchor], kept inside the overlay horizontally.
class _BelowAnchor extends SingleChildLayoutDelegate {
  final Rect anchor;

  const _BelowAnchor(this.anchor);

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    // shortcut: always opens below and never flips, upgrade when a trigger
    // sits near the bottom of the window.
    final maxX = (size.width - childSize.width).clamp(0.0, double.infinity);
    final x = (anchor.center.dx - childSize.width / 2).clamp(0.0, maxX);
    return Offset(x, anchor.bottom + 8);
  }

  @override
  bool shouldRelayout(_BelowAnchor oldDelegate) => anchor != oldDelegate.anchor;
}
