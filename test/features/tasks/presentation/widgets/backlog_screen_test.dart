import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/screens/backlog_screen.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/backlog/backlog_draggable_item.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_platform_draggable.dart';
import 'package:dotmaterial/dotmaterial.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

        // Verify search icon (bar stays closed) and add button exist
        expect(find.byIcon(Icons.search), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        expect(find.text('Add Task'), findsOneWidget);
      },
    );

    testWidgets(
      'search icon opens the floating bar, typing filters and escape clears and closes',
      (tester) async {
        final now = DateTime.now();
        when(
          () => mockTaskRepo.getUnscheduled(
            prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
          ),
        ).thenAnswer(
          (_) async => [
            Task(id: 'a', title: 'Alpha chore', createdAt: now),
            Task(id: 'b', title: 'Beta chore', createdAt: now),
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
              filterModeRepositoryProvider.overrideWithValue(
                mockFilterModeRepo,
              ),
            ],
            child: const MaterialApp(home: Scaffold(body: BacklogScreen())),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.search));
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsOneWidget);
        expect(
          tester.getSize(find.byType(FuzzySearchBar)).width,
          lessThanOrEqualTo(360),
        );
        expect(
          tester.getTopRight(find.byType(FuzzySearchBar)).dx,
          lessThanOrEqualTo(
            tester
                    .getTopRight(
                      find.widgetWithIcon(IconButton, Icons.search_off),
                    )
                    .dx +
                16,
          ),
        );

        await tester.enterText(find.byType(TextField), 'Alpha');
        await tester.pumpAndSettle();
        expect(find.text('Alpha chore'), findsOneWidget);
        expect(find.text('Beta chore'), findsNothing);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsNothing);
        expect(find.text('Beta chore'), findsOneWidget);
      },
    );

    testWidgets('slash key opens the search bar', (tester) async {
      when(
        () => mockTaskRepo.getUnscheduled(
          prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
        ),
      ).thenAnswer((_) async => []);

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

      await tester.sendKeyEvent(LogicalKeyboardKey.slash);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus,
        isTrue,
      );
    });

    testWidgets(
      'deadlines tab nests inheriting subtasks, detaches differing ones and disables dragging',
      (tester) async {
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
              id: 'dl-parent',
              title: 'Parent with deadline',
              createdAt: now,
              deadline: now.add(const Duration(days: 5)),
            ),
            Task(
              id: 'dl-child',
              title: 'Child inherits deadline',
              createdAt: now,
              parentId: 'dl-parent',
            ),
            Task(
              id: 'dl-child-own',
              title: 'Child own deadline',
              createdAt: now,
              parentId: 'dl-parent',
              deadline: now.add(const Duration(days: 1)),
            ),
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
              filterModeRepositoryProvider.overrideWithValue(
                mockFilterModeRepo,
              ),
            ],
            child: const MaterialApp(home: Scaffold(body: BacklogScreen())),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TaskPlatformDraggable), findsWidgets);

        await tester.tap(find.text('Deadlines'));
        await tester.pumpAndSettle();

        expect(find.byType(TaskPlatformDraggable), findsNothing);

        expect(find.text('Parent no deadline'), findsNothing);
        int depthOf(String title) => tester
            .widget<BacklogDraggableItem>(
              find.ancestor(
                of: find.text(title),
                matching: find.byType(BacklogDraggableItem),
              ),
            )
            .node
            .depth;
        double topOf(String title) => tester.getTopLeft(find.text(title)).dy;

        expect(depthOf('Child own deadline'), 0);
        expect(depthOf('Near subtask'), 0);
        expect(depthOf('Parent with deadline'), 0);
        expect(depthOf('Child inherits deadline'), 1);
        expect(topOf('Child own deadline'), lessThan(topOf('Near subtask')));
        expect(topOf('Near subtask'), lessThan(topOf('Parent with deadline')));
        expect(
          topOf('Parent with deadline'),
          lessThan(topOf('Child inherits deadline')),
        );
        expect(
          topOf('Child inherits deadline'),
          lessThan(topOf('Far deadline')),
        );
      },
    );
  });
}
