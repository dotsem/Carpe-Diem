import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/screens/backlog_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_repositories.dart';

void main() {
  group('tasks', () {
    late MockTaskRepository mockTaskRepo;
    late MockProjectRepository mockProjectRepo;
    late MockLabelRepository mockLabelRepo;
    late MockHistoryRepository mockHistoryRepo;
    late MockKeyValueRepository mockSettingsRepo;
    late MockTagRepository mockTagRepo;
    late MockTagIconRepository mockTagIconRepo;
    late MockFilterModeRepository mockFilterModeRepo;

    setUp(() {
      mockTaskRepo = MockTaskRepository();
      mockProjectRepo = MockProjectRepository();
      mockLabelRepo = MockLabelRepository();
      mockHistoryRepo = MockHistoryRepository();
      mockSettingsRepo = MockKeyValueRepository();
      mockTagRepo = MockTagRepository();
      mockTagIconRepo = MockTagIconRepository();
      mockFilterModeRepo = MockFilterModeRepository();

      when(() => mockSettingsRepo.getAll()).thenAnswer((_) async => {});
      when(() => mockProjectRepo.getAll()).thenAnswer((_) async => []);
      when(() => mockLabelRepo.getAll()).thenAnswer((_) async => []);
      when(() => mockTagRepo.getAll()).thenAnswer((_) async => []);
      when(() => mockTagIconRepo.getAllIconDatas()).thenAnswer((_) async => {});
      when(() => mockFilterModeRepo.getAll()).thenAnswer((_) async => []);
      when(
        () => mockTaskRepo.getByDate(
          any(),
          prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
        ),
      ).thenAnswer((_) async => []);
      when(() => mockTaskRepo.getOverdue(any())).thenAnswer((_) async => []);
    });

    testWidgets(
      'should render Backlog Screen items and search inputs correctly',
      (tester) async {
        final backlogTasks = [
          Task(
            id: 't-backlog-1',
            title: 'Legacy code cleanup',
            createdAt: DateTime.now(),
          ),
        ];

        when(
          () => mockTaskRepo.getUnscheduled(
            prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
          ),
        ).thenAnswer((_) async => backlogTasks);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              taskRepositoryProvider.overrideWithValue(mockTaskRepo),
              projectRepositoryProvider.overrideWithValue(mockProjectRepo),
              labelRepositoryProvider.overrideWithValue(mockLabelRepo),
              historyRepositoryProvider.overrideWithValue(mockHistoryRepo),
              keyValueRepositoryProvider.overrideWithValue(mockSettingsRepo),
              tagRepositoryProvider.overrideWithValue(mockTagRepo),
              tagIconRepositoryProvider.overrideWithValue(mockTagIconRepo),
              filterModeRepositoryProvider.overrideWithValue(
                mockFilterModeRepo,
              ),
            ],
            child: const MaterialApp(home: Scaffold(body: BacklogScreen())),
          ),
        );

        // Trigger initialization and loaders
        await tester.pumpAndSettle();

        // Verify header texts are rendered
        expect(find.text('Backlog'), findsOneWidget);
        expect(find.text('Tasks without a scheduled date'), findsOneWidget);

        // Verify the task card is loaded from unscheduled tasks
        expect(find.text('Legacy code cleanup'), findsOneWidget);

        // Verify search and add buttons exist
        expect(find.byType(TextField), findsOneWidget);
        expect(find.text('Add Task'), findsOneWidget);
      },
    );

    testWidgets('deadlines tab lists open deadline tasks flat, nearest first', (
      tester,
    ) async {
      final now = DateTime.now();
      when(() => mockSettingsRepo.get(any())).thenAnswer((_) async => null);
      when(() => mockSettingsRepo.set(any(), any())).thenAnswer((_) async {});
      when(
        () => mockTaskRepo.getUnscheduled(
          prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
        ),
      ).thenAnswer(
        (_) async => [
          Task(id: 'parent', title: 'Parent no deadline', createdAt: now),
          Task(
            id: 'far',
            title: 'Far deadline',
            createdAt: now,
            deadline: now.add(const Duration(days: 20)),
          ),
          Task(
            id: 'child',
            title: 'Near subtask',
            createdAt: now,
            parentId: 'parent',
            deadline: now.add(const Duration(days: 2)),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            taskRepositoryProvider.overrideWithValue(mockTaskRepo),
            projectRepositoryProvider.overrideWithValue(mockProjectRepo),
            labelRepositoryProvider.overrideWithValue(mockLabelRepo),
            historyRepositoryProvider.overrideWithValue(mockHistoryRepo),
            keyValueRepositoryProvider.overrideWithValue(mockSettingsRepo),
            tagRepositoryProvider.overrideWithValue(mockTagRepo),
            tagIconRepositoryProvider.overrideWithValue(mockTagIconRepo),
            filterModeRepositoryProvider.overrideWithValue(mockFilterModeRepo),
          ],
          child: const MaterialApp(home: Scaffold(body: BacklogScreen())),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Deadlines'));
      await tester.pumpAndSettle();

      expect(find.text('Parent no deadline'), findsNothing);
      final near = tester.getTopLeft(find.text('Near subtask')).dy;
      final far = tester.getTopLeft(find.text('Far deadline')).dy;
      expect(near, lessThan(far));
    });
  });
}
