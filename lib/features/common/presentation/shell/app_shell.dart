import 'package:carpe_diem/core/constants/app_motion.dart';
import 'package:carpe_diem/core/theme/app_breakpoints.dart';
import 'package:carpe_diem/core/undo_redo/undo_redo_provider.dart';
import 'package:carpe_diem/features/common/presentation/providers/window_title_provider.dart';
import 'package:carpe_diem/features/common/presentation/shell/action_toast_handler.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_container.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_provider.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_state.dart';
import 'package:carpe_diem/features/common/presentation/shell/side_nav.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/constants/settings_constants.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/parent_completion_prompt_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/dialogs/complete_parent_prompt_dialog.dart';
import 'package:carpe_diem/routes/keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AppShell extends ConsumerStatefulWidget {
  final Widget child;

  const AppShell({required this.child, super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with SingleTickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey _sidebarKey = GlobalKey();
  late final AnimationController _panelController;
  late final Animation<double> _panelCurve;

  @override
  void initState() {
    super.initState();
    _panelController = AnimationController(
      vsync: this,
      duration: AppDurations.layout,
    );
    _panelCurve = CurvedAnimation(
      parent: _panelController,
      curve: AppCurves.enter,
      reverseCurve: AppCurves.exit,
    );
    if (ref.read(rightSidebarProvider).isOpen) {
      _panelController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _panelController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.child != oldWidget.child) {
      _dismissPopups();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(rightSidebarProvider.notifier).close();
        }
      });
    }
  }

  void _dismissPopups() {
    final state = shellNavigatorKey.currentState;
    if (state != null) {
      state.popUntil((route) => route.isFirst);
    }
  }

  void _updateWindowTitle(WidgetRef ref, String path) {
    final titleNotifier = ref.read(windowTitleProvider.notifier);

    if (path == '/') {
      titleNotifier.updateTitle(subtitle: 'Today');
    } else if (path == '/tasks') {
      titleNotifier.updateTitle(subtitle: 'Backlog');
    } else if (path == '/projects') {
      titleNotifier.updateTitle(subtitle: 'All Projects');
    } else if (path == '/settings') {
      titleNotifier.updateTitle(subtitle: 'Settings');
    } else if (path.startsWith('/projects/')) {
      // Handled by ProjectDetailScreen
    } else {
      titleNotifier.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final animationsEnabled =
        ref.watch(settingsProvider).get(Settings.animationsEnabled) &&
        !MediaQuery.disableAnimationsOf(context);
    _panelController.duration = animationsEnabled
        ? AppDurations.layout
        : Duration.zero;

    ref.listen<UndoRedoState>(undoRedoProvider, (previous, next) {
      ActionToastHandler.handleUndoRedoStateChange(ref, context, next);
    });

    ref.listen<Task?>(parentCompletionPromptProvider, (_, parent) {
      if (parent == null) return;
      ref.read(parentCompletionPromptProvider.notifier).clear();
      showDialog<void>(
        context: context,
        builder: (_) => CompleteParentPromptDialog(parent: parent),
      );
    });

    final isMobile = context.isMobile;
    final settings = ref.watch(settingsProvider);
    final isDocked =
        !isMobile &&
        settings.get(Settings.rightPanelPresentation) ==
            RightPanelPresentation.docked &&
        context.isScreenAtLeast(AppBreakpoint.lg);

    final currentPath = GoRouterState.of(context).uri.toString();
    final rightSidebarState = ref.watch(rightSidebarProvider);

    ref.listen<RightSidebarState>(rightSidebarProvider, (previous, next) {
      if (next.isOpen && !(previous?.isOpen ?? false)) {
        _panelController.forward();
      } else if (!next.isOpen && (previous?.isOpen ?? false)) {
        _panelController.reverse();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateWindowTitle(ref, currentPath);
    });

    return MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(disableAnimations: !animationsEnabled),
      child: Scaffold(
        key: _scaffoldKey,
        drawer: isMobile
            ? Drawer(
                width: 280,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                child: SideNav(currentPath: currentPath, isMobile: true),
              )
            : null,
        body: AnimatedBuilder(
          animation: _panelCurve,
          builder: (context, _) {
            final showPanel =
                rightSidebarState.isOpen || _panelController.value > 0;

            return Row(
              children: [
                if (!isMobile) ...[
                  SizedBox(
                    width: 220,
                    child: SideNav(currentPath: currentPath, isMobile: false),
                  ),
                  const VerticalDivider(width: 1),
                ],
                Expanded(
                  child: Stack(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: currentPath == '/settings'
                              ? 0
                              : (isMobile ? 16 : 32),
                        ),
                        child: widget.child,
                      ),
                      if (isMobile)
                        Positioned(
                          top: 12,
                          left: 12,
                          child: Builder(
                            builder: (context) => IconButton(
                              icon: const Icon(Icons.menu),
                              onPressed: () =>
                                  Scaffold.of(context).openDrawer(),
                              style: IconButton.styleFrom(
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.surface.withValues(alpha: 0.8),
                                foregroundColor: Theme.of(
                                  context,
                                ).colorScheme.onSurface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (!isDocked && showPanel) ...[
                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () =>
                                ref.read(rightSidebarProvider.notifier).close(),
                            child: Container(
                              color: Colors.black.withValues(
                                alpha: 0.3 * _panelCurve.value,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 0,
                          bottom: 0,
                          right: 0,
                          width: isMobile ? 320 : 420,
                          child: FractionalTranslation(
                            translation: Offset(1.0 - _panelCurve.value, 0),
                            child: Material(
                              elevation: 16,
                              color: Theme.of(context).colorScheme.surface,
                              child: RightSidebarContainer(key: _sidebarKey),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isDocked && showPanel)
                  ClipRect(
                    child: SizedBox(
                      width: 420 * _panelCurve.value,
                      child: OverflowBox(
                        minWidth: 420,
                        maxWidth: 420,
                        alignment: Alignment.topLeft,
                        child: SizedBox(
                          width: 420,
                          child: RightSidebarContainer(key: _sidebarKey),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
