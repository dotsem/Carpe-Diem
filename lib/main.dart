import 'dart:ui';

import 'package:carpe_diem/core/constants/app_constants.dart';
import 'package:carpe_diem/core/theme/app_theme.dart';
import 'package:carpe_diem/core/toast/toast_utils.dart';
import 'package:carpe_diem/features/common/data/database/database_helper.dart';
import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/common/presentation/shortcuts/app_shortcuts.dart';
import 'package:carpe_diem/features/filter/presentation/providers/filter_modes_provider.dart';
import 'package:carpe_diem/features/filter/presentation/providers/filter_provider.dart';
import 'package:carpe_diem/features/labels/presentation/providers/label_provider.dart';
import 'package:carpe_diem/features/projects/presentation/providers/project_provider.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tags/presentation/providers/tag_icon_provider.dart';
import 'package:carpe_diem/features/tags/presentation/providers/tag_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/backlog_label_tab_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_layout_provider.dart';
import 'package:carpe_diem/routes/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:toastification/toastification.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  installErrorHandlers();
  await DatabaseHelper.initialize();
  final dbHelper = DatabaseHelper();
  final database = await dbHelper.database;

  final container = ProviderContainer(
    // why: sqlite failures are not transient, so riverpod 3 auto-retry would only mask them
    retry: (_, _) => null,
    overrides: [databaseProvider.overrideWithValue(database)],
  );

  // Eagerly load all providers before running the app to ensure data is ready on first frame
  await container.read(settingsProvider.notifier).loadSettings();
  await container.read(filterProvider.notifier).loadFilter();
  await container.read(filterModesProvider.notifier).loadModes();
  await container.read(labelProvider.notifier).loadLabels();
  await container.read(backlogLabelTabProvider.notifier).loadLastActiveTab();
  await container.read(taskLayoutProvider.notifier).loadTaskLayout();
  await container.read(tagProvider.notifier).loadTags();
  await container.read(tagIconProvider.notifier).loadIcons();
  await container.read(projectProvider.notifier).loadProjects();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const CarpeDiemApp(),
    ),
  );
}

void installErrorHandlers() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    ToastUtils.showError(details.exceptionAsString());
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Unhandled asynchronous error: $error');
    debugPrintStack(stackTrace: stack);
    ToastUtils.showError(error.toString());
    return true;
  };
}

class CarpeDiemApp extends ConsumerWidget {
  const CarpeDiemApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch settings state to trigger rebuilds on settings changes
    final settings = ref.watch(settingsProvider);

    return ToastificationWrapper(
      child: MaterialApp.router(
        title: AppConstants.appName,
        theme: AppTheme.light(null),
        darkTheme: AppTheme.dark(null),
        themeMode: settings.get(Settings.themeMode),
        routerConfig: appRouter,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('en', 'US'), Locale('en', 'GB')],
        locale: settings.get(Settings.firstDayOfWeek) == DateTime.monday
            ? const Locale('en', 'GB')
            : const Locale('en', 'US'),
        builder: (context, child) {
          return GlobalShortcuts(child: child!);
        },
      ),
    );
  }
}
