import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/selected_date_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/screens/home_screen.dart';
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
        () => mockTaskRepo.getUnscheduled(
          prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
        ),
      ).thenAnswer((_) async => []);
      when(() => mockTaskRepo.getOverdue(any())).thenAnswer((_) async => []);
    });

    testWidgets(
      'should render Home Screen details, DaySelector, and tasks list',
      (tester) async {
        final today = DateTime.now();
        final tasksList = [
          Task(
            id: 't-today-1',
            title: 'Code widget test',
            createdAt: today,
            scheduledDate: today,
          ),
        ];

        // Return tasks when loading for date
        when(
          () => mockTaskRepo.getByDate(
            any(),
            prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
          ),
        ).thenAnswer((_) async => tasksList);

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
            child: const MaterialApp(home: Scaffold(body: HomeScreen())),
          ),
        );

        // Trigger initialization frame and async providers
        await tester.pump();
        await tester.pumpAndSettle();

        // Verify page displays Today
        expect(find.text('Today'), findsOneWidget);

        // Verify the day selector is rendered
        expect(find.text('Today'), findsOneWidget); // Header
        expect(find.text('Add Task'), findsOneWidget);

        // Verify the loaded scheduled task card
        expect(find.text('Code widget test'), findsOneWidget);
      },
    );

    testWidgets(
      'ctrl-click starts selection with checkboxes and the bulk bar, Esc ends it',
      (tester) async {
        tester.view.physicalSize = const Size(1600, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        final today = DateTime.now();
        when(
          () => mockTaskRepo.getByDate(
            any(),
            prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
          ),
        ).thenAnswer(
          (_) async => [
            Task(
              id: 'a',
              title: 'Task A',
              createdAt: today,
              scheduledDate: today,
            ),
            Task(
              id: 'b',
              title: 'Task B',
              createdAt: today,
              scheduledDate: today,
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
            child: const MaterialApp(home: Scaffold(body: HomeScreen())),
          ),
        );
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.byType(Checkbox), findsNothing);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.tap(find.text('Task A'));
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();

        expect(find.byType(Checkbox), findsNWidgets(2));
        expect(find.text('1 task selected'), findsOneWidget);

        await tester.tap(find.text('Task B'));
        await tester.pumpAndSettle();
        expect(find.text('2 tasks selected'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(find.byType(Checkbox), findsNothing);
        expect(find.textContaining('selected'), findsNothing);
      },
    );

    testWidgets(
      'a stale selected date jumps to today and schedules due tasks',
      (tester) async {
        final today = DateTime.now().normalize;
        final due = Task(
          id: 'due',
          title: 'Due today',
          createdAt: today,
          deadline: today,
        );
        when(
          () => mockTaskRepo.getByDate(
            any(),
            prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
          ),
        ).thenAnswer((_) async => []);
        when(
          () => mockTaskRepo.getUnscheduled(),
        ).thenAnswer((_) async => [due]);
        when(() => mockTaskRepo.updateAll(any())).thenAnswer((_) async {});
        final container = ProviderContainer(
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
        );
        addTearDown(container.dispose);
        container
            .read(selectedDateProvider.notifier)
            .select(today.subtract(const Duration(days: 1)));

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: Scaffold(body: HomeScreen())),
          ),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        expect(container.read(selectedDateProvider).normalize, today);
        final updates =
            verify(() => mockTaskRepo.updateAll(captureAny())).captured.last
                as List<Task>;
        expect(updates.single.scheduledDate, today);
      },
    );
  });
}
