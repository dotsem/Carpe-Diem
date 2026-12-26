import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;

final FutureProviderFamily<List<Task>, String> subtasksProvider =
    FutureProvider.family<List<Task>, String>((ref, parentId) async {
      ref.watch(taskProvider);
      final repo = ref.watch(taskRepositoryProvider);
      return await repo.getByParent(parentId);
    });

final FutureProviderFamily<Task?, String> taskByIdProvider =
    FutureProvider.family<Task?, String>((ref, id) async {
      ref.watch(taskProvider);
      final repo = ref.watch(taskRepositoryProvider);
      return await repo.getById(id);
    });

/// All loaded subtasks by id. Only notifies when a subtask changes.
class LoadedSubtasksNotifier extends Notifier<Map<String, Task>> {
  @override
  Map<String, Task> build() => {
    for (final t in ref.watch(taskProvider).allTasks)
      if (t.parentId != null) t.id: t,
  };

  @override
  bool updateShouldNotify(Map<String, Task> previous, Map<String, Task> next) =>
      !mapEquals(previous, next);
}

final loadedSubtasksProvider =
    NotifierProvider<LoadedSubtasksNotifier, Map<String, Task>>(
      LoadedSubtasksNotifier.new,
    );

class CollapsedSubtasksNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};

  void toggleCollapse(String parentId) {
    if (state.contains(parentId)) {
      state = {...state}..remove(parentId);
    } else {
      state = {...state}..add(parentId);
    }
  }

  bool isCollapsed(String parentId) => state.contains(parentId);
}

final collapsedSubtasksProvider =
    NotifierProvider<CollapsedSubtasksNotifier, Set<String>>(() {
      return CollapsedSubtasksNotifier();
    });
