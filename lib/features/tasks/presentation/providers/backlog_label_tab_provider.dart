import 'package:carpe_diem/features/common/data/repositories/interfaces.dart';
import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/filter/presentation/providers/filter_provider.dart';
import 'package:carpe_diem/features/labels/data/models/label.dart';
import 'package:carpe_diem/features/labels/presentation/providers/label_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum BacklogLabelTabScope { all, deadlines, label, inbox }

const String keyLastActiveTab =
    'last_active_tab'; // TODO: relocate this to a centralized place

@immutable
class BacklogLabelTabState {
  final BacklogLabelTabScope scope;
  final String? labelId;

  const BacklogLabelTabState.all()
    : scope = BacklogLabelTabScope.all,
      labelId = null;
  const BacklogLabelTabState.deadlines()
    : scope = BacklogLabelTabScope.deadlines,
      labelId = null;
  const BacklogLabelTabState.inbox()
    : scope = BacklogLabelTabScope.inbox,
      labelId = null;
  const BacklogLabelTabState.label(String id)
    : scope = BacklogLabelTabScope.label,
      labelId = id;

  /// Reconstruct the state from the string value stored in the repository.
  /// Must be a valid ID
  factory BacklogLabelTabState.fromString(
    String lastActiveTab, {
    Set<String>? validLabelIds,
  }) {
    if (lastActiveTab == 'inbox') {
      return const BacklogLabelTabState.inbox();
    }
    if (lastActiveTab == 'deadlines') {
      return const BacklogLabelTabState.deadlines();
    }

    if (validLabelIds != null && validLabelIds.contains(lastActiveTab)) {
      return BacklogLabelTabState.label(lastActiveTab);
    }

    return const BacklogLabelTabState.all();
  }

  /// Position of this tab in [tabs], falling back to the "All" tab.
  int getIndex(List<BacklogLabelTabState> tabs) =>
      tabs.indexOf(this).clamp(0, tabs.length - 1);

  /// Whether [task] belongs in this tab; [combinedLabels] includes the
  /// labels inherited from the task's project and [deadline] is the one
  /// resolved by `effectiveDeadline`.
  bool matches(Task task, Set<String> combinedLabels, DateTime? deadline) =>
      switch (scope) {
        BacklogLabelTabScope.all => true,
        BacklogLabelTabScope.deadlines => deadline != null && !task.isCompleted,
        BacklogLabelTabScope.inbox => combinedLabels.isEmpty,
        BacklogLabelTabScope.label => combinedLabels.contains(labelId),
      };

  @override
  bool operator ==(Object other) =>
      other is BacklogLabelTabState &&
      other.scope == scope &&
      other.labelId == labelId;

  @override
  int get hashCode => Object.hash(scope, labelId);
}

/// Backlog tabs in display order; the single source for tab indices.
/// The inbox tab only exists while any label exists.
List<BacklogLabelTabState> backlogTabs(
  List<Label> visibleLabels, {
  required bool hasLabels,
}) => [
  const BacklogLabelTabState.all(),
  const BacklogLabelTabState.deadlines(),
  for (final label in visibleLabels) BacklogLabelTabState.label(label.id),
  if (hasLabels) const BacklogLabelTabState.inbox(),
];

class BacklogLabelTabNotifier extends Notifier<BacklogLabelTabState> {
  late final IKeyValueRepository _repo;

  @override
  BacklogLabelTabState build() {
    _repo = ref.watch(keyValueRepositoryProvider);
    ref.listen(labelProvider, (previous, next) {
      if (next.labels.isEmpty && state.scope == BacklogLabelTabScope.inbox) {
        selectAll();
      } else if (state.scope == BacklogLabelTabScope.label &&
          !next.labels.any((l) => l.id == state.labelId)) {
        selectAll();
      }
    });
    ref.listen(filterProvider, (previous, next) {
      if (next.isBypassed) return;
      final filter = next.filter;
      if (state.scope == BacklogLabelTabScope.label) {
        final isExcluded = filter.labelIdsExcluded.contains(state.labelId);
        final isNotIncluded =
            filter.labelIdsIncluded.isNotEmpty &&
            !filter.labelIdsIncluded.contains(state.labelId);
        if (isExcluded || isNotIncluded) {
          selectAll();
        }
      } else if (state.scope == BacklogLabelTabScope.inbox &&
          filter.labelIdsIncluded.isNotEmpty) {
        selectAll();
      }
    });
    return const BacklogLabelTabState.all();
  }

  Future<void> loadLastActiveTab() async {
    final lastActiveTab = await _repo.get(keyLastActiveTab);
    if (lastActiveTab == null) {
      state = const BacklogLabelTabState.all();
      return;
    }
    final validLabelIds = ref
        .read(labelProvider)
        .labels
        .map((l) => l.id)
        .toSet();
    state = BacklogLabelTabState.fromString(
      lastActiveTab,
      validLabelIds: validLabelIds,
    );
  }

  Future<void> saveLastActiveTab() async {
    try {
      await _repo.set(keyLastActiveTab, state.labelId ?? state.scope.name);
    } on Object catch (e) {
      debugPrint('Failed to save last active tab: $e');
    }
  }

  void select(BacklogLabelTabState tab) {
    state = tab;
    saveLastActiveTab();
  }

  void selectAll() => select(const BacklogLabelTabState.all());

  void selectDeadlines() => select(const BacklogLabelTabState.deadlines());

  void selectInbox() => select(const BacklogLabelTabState.inbox());

  void selectLabel(String labelId) =>
      select(BacklogLabelTabState.label(labelId));

  List<Label> _getVisibleLabels() {
    final allLabels = ref.read(labelProvider).labels;
    final filterState = ref.read(filterProvider);
    if (filterState.isBypassed) return allLabels;
    final filter = filterState.filter;
    return allLabels.where((label) {
      if (filter.labelIdsExcluded.contains(label.id)) return false;
      if (filter.labelIdsIncluded.isNotEmpty &&
          !filter.labelIdsIncluded.contains(label.id)) {
        return false;
      }
      return true;
    }).toList();
  }

  void nextTab() => _cycle(1);

  void prevTab() => _cycle(-1);

  void _cycle(int delta) {
    final tabs = backlogTabs(
      _getVisibleLabels(),
      hasLabels: ref.read(labelProvider).labels.isNotEmpty,
    );
    select(tabs[(state.getIndex(tabs) + delta) % tabs.length]);
  }
}

final backlogLabelTabProvider =
    NotifierProvider<BacklogLabelTabNotifier, BacklogLabelTabState>(
      BacklogLabelTabNotifier.new,
    );
