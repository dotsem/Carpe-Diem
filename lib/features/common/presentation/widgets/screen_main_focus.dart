import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A screen's root [Focus], which takes focus back once the right sidebar
/// closes and nothing else holds it.
///
/// Without this the screen's shortcuts (/, ctrl+f) get no key events after the
/// sidebar's focus scope is disposed.
class ScreenMainFocus extends ConsumerWidget {
  final FocusNode focusNode;
  final String debugLabel;
  final Widget child;

  const ScreenMainFocus({
    required this.focusNode,
    required this.debugLabel,
    required this.child,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(rightSidebarProvider, (previous, next) {
      if (!(previous?.isOpen ?? false) || next.isOpen) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final focus = FocusManager.instance.primaryFocus;
        if (focus == null || focus is FocusScopeNode) focusNode.requestFocus();
      });
    });
    return Focus(
      focusNode: focusNode,
      autofocus: true,
      debugLabel: debugLabel,
      child: child,
    );
  }
}
