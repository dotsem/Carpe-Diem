import 'package:flutter/widgets.dart';

/// State behind a header search: the query text, its focus and whether the
/// floating bar is shown.
class HeaderSearchController {
  final text = TextEditingController();
  final focus = FocusNode();
  final portal = OverlayPortalController();

  bool get isOpen => portal.isShowing;

  void open() {
    if (!portal.isShowing) portal.show();
    WidgetsBinding.instance.addPostFrameCallback((_) => focus.requestFocus());
  }

  /// Hides the bar and drops the query so no filter outlives its visible field.
  void close() {
    text.clear();
    if (portal.isShowing) portal.hide();
  }

  void dispose() {
    text.dispose();
    focus.dispose();
  }
}
