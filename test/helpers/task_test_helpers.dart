import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:mocktail/mocktail.dart';

import 'fake_unit_of_work.dart';
import 'mock_repositories.dart';

Task createTestTask({
  String id = 't1',
  String title = 'Test Task',
  String? description,
  String? parentId,
  TaskStatus status = TaskStatus.todo,
  DateTime? scheduledDate,
  String? projectId,
  bool isUrgent = false,
  DateTime? deadline,
  DateTime? createdAt,
  DateTime? completedAt,
  String? blockedById,
  String sortOrder = '',
  List<String> labelIds = const [],
  List<String> tagIds = const [],
  String? blockerTitle,
  TaskStatus? blockerStatus,
}) {
  return Task(
    id: id,
    title: title,
    description: description,
    parentId: parentId,
    status: status,
    scheduledDate: scheduledDate,
    projectId: projectId,
    isUrgent: isUrgent,
    deadline: deadline,
    createdAt: createdAt ?? DateTime(2026),
    completedAt: completedAt,
    blockedById: blockedById,
    sortOrder: sortOrder,
    labelIds: labelIds,
    tagIds: tagIds,
    blockerTitle: blockerTitle,
    blockerStatus: blockerStatus,
  );
}

class TestTaskRepositories {
  final MockTaskRepository mockTaskRepo;
  final MockProjectRepository mockProjectRepo;
  final MockHistoryRepository mockHistoryRepo;
  final MockKeyValueRepository mockSettingsRepo;
  final MockLabelRepository mockLabelRepo;
  final MockTagRepository mockTagRepo;
  final MockTagIconRepository mockTagIconRepo;
  final MockFilterModeRepository mockFilterModeRepo;

  TestTaskRepositories({
    MockTaskRepository? taskRepo,
    MockProjectRepository? projectRepo,
    MockHistoryRepository? historyRepo,
    MockKeyValueRepository? settingsRepo,
    MockLabelRepository? labelRepo,
    MockTagRepository? tagRepo,
    MockTagIconRepository? tagIconRepo,
    MockFilterModeRepository? filterModeRepo,
  }) : mockTaskRepo = taskRepo ?? MockTaskRepository(),
       mockProjectRepo = projectRepo ?? MockProjectRepository(),
       mockHistoryRepo = historyRepo ?? MockHistoryRepository(),
       mockSettingsRepo = settingsRepo ?? MockKeyValueRepository(),
       mockLabelRepo = labelRepo ?? MockLabelRepository(),
       mockTagRepo = tagRepo ?? MockTagRepository(),
       mockTagIconRepo = tagIconRepo ?? MockTagIconRepository(),
       mockFilterModeRepo = filterModeRepo ?? MockFilterModeRepository();

  void setupDefaultStubs() {
    when(mockSettingsRepo.getAll).thenAnswer((_) async => {});
    when(() => mockSettingsRepo.set(any(), any())).thenAnswer((_) async => {});
    when(() => mockSettingsRepo.delete(any())).thenAnswer((_) async => {});
    when(
      () => mockTaskRepo.getByDate(
        any(),
        prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
        prioritizeOverdue: any(named: 'prioritizeOverdue'),
      ),
    ).thenAnswer((_) async => []);
    when(() => mockTaskRepo.getOverdue(any())).thenAnswer((_) async => []);
    when(
      () => mockTaskRepo.getUnscheduled(
        prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
        prioritizeOverdue: any(named: 'prioritizeOverdue'),
      ),
    ).thenAnswer((_) async => []);
    when(mockTaskRepo.getUnscheduled).thenAnswer((_) async => []);
    when(() => mockTaskRepo.updateAll(any())).thenAnswer((_) async {});
    when(() => mockTaskRepo.getByParent(any())).thenAnswer((_) async => []);
    when(() => mockTaskRepo.getByProject(any())).thenAnswer((_) async => []);
    when(
      () => mockTaskRepo.getByProjectUnscheduled(
        any(),
        prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
        prioritizeOverdue: any(named: 'prioritizeOverdue'),
      ),
    ).thenAnswer((_) async => []);
    when(() => mockTaskRepo.getById(any())).thenAnswer((_) async => null);
    when(() => mockTaskRepo.delete(any())).thenAnswer((_) async => {});
    when(() => mockTaskRepo.cleanupHistory(any())).thenAnswer((_) async => 0);
    when(mockLabelRepo.getAll).thenAnswer((_) async => []);
    when(mockTagRepo.getAll).thenAnswer((_) async => []);
    when(mockProjectRepo.getAll).thenAnswer((_) async => []);
    when(mockTagIconRepo.getAllIconDatas).thenAnswer((_) async => {});
    when(mockFilterModeRepo.getAll).thenAnswer((_) async => []);
  }

  List<Override> get providerOverrides => [
    unitOfWorkProvider.overrideWithValue(FakeUnitOfWork()),
    taskRepositoryProvider.overrideWithValue(mockTaskRepo),
    projectRepositoryProvider.overrideWithValue(mockProjectRepo),
    historyRepositoryProvider.overrideWithValue(mockHistoryRepo),
    keyValueRepositoryProvider.overrideWithValue(mockSettingsRepo),
    labelRepositoryProvider.overrideWithValue(mockLabelRepo),
    tagRepositoryProvider.overrideWithValue(mockTagRepo),
    tagIconRepositoryProvider.overrideWithValue(mockTagIconRepo),
    filterModeRepositoryProvider.overrideWithValue(mockFilterModeRepo),
  ];

  ProviderContainer createContainer() {
    return ProviderContainer(overrides: providerOverrides);
  }
}
