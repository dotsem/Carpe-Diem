import 'package:carpe_diem/core/undo_redo/unit_of_work.dart';
import 'package:carpe_diem/features/common/data/database/sqlite_session.dart';
import 'package:carpe_diem/features/common/data/repositories/interfaces.dart';
import 'package:carpe_diem/features/filter/data/repositories/filter_mode_repository.dart';
import 'package:carpe_diem/features/history/data/repositories/history_insights_repository.dart';
import 'package:carpe_diem/features/history/data/repositories/history_repository.dart';
import 'package:carpe_diem/features/labels/data/repositories/label_repository.dart';
import 'package:carpe_diem/features/projects/data/repositories/project_repository.dart';
import 'package:carpe_diem/features/settings/data/repositories/settings_repository.dart';
import 'package:carpe_diem/features/tags/data/repositories/tag_icon_repository.dart';
import 'package:carpe_diem/features/tags/data/repositories/tag_repository.dart';
import 'package:carpe_diem/features/tasks/data/repositories/task_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

final databaseProvider = Provider<Database>((ref) {
  throw UnimplementedError(
    'databaseProvider must be overridden in ProviderScope',
  );
});

final sqliteSessionProvider = Provider<SqliteSession>((ref) {
  return SqliteSession(ref.watch(databaseProvider));
});

final unitOfWorkProvider = Provider<IUnitOfWork>((ref) {
  return ref.watch(sqliteSessionProvider);
});

final keyValueRepositoryProvider = Provider<IKeyValueRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return SettingsRepository(db);
});

final labelRepositoryProvider = Provider<ILabelRepository>((ref) {
  return LabelRepository(ref.watch(sqliteSessionProvider));
});

final projectRepositoryProvider = Provider<IProjectRepository>((ref) {
  return ProjectRepository(ref.watch(sqliteSessionProvider));
});

final taskRepositoryProvider = Provider<ITaskRepository>((ref) {
  return TaskRepository(ref.watch(sqliteSessionProvider));
});

final historyRepositoryProvider = Provider<IHistoryRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return HistoryRepository(db);
});

final historyInsightsRepositoryProvider = Provider<IHistoryInsightsRepository>((
  ref,
) {
  final db = ref.watch(databaseProvider);
  return HistoryInsightsRepository(db);
});

final tagRepositoryProvider = Provider<ITagRepository>((ref) {
  return TagRepository(ref.watch(sqliteSessionProvider));
});

final tagIconRepositoryProvider = Provider<ITagIconRepository>((ref) {
  return TagIconRepository(ref.watch(sqliteSessionProvider));
});

final filterModeRepositoryProvider = Provider<IFilterModeRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return FilterModeRepository(db);
});
