import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_provider.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_state.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_deadline_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/home/upcoming_deadlines_popover.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_card/task_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/task_test_helpers.dart';

void main() {
  group('UpcomingDeadlinesPopover', () {
    late TestTaskRepositories repos;
    late ProviderContainer container;
    var closed = 0;

    setUpAll(() => registerFallbackValue(createTestTask()));

    setUp(() {
      repos = TestTaskRepositories()..setupDefaultStubs();
      when(() => repos.mockTaskRepo.update(any())).thenAnswer((_) async {});
      closed = 0;
    });

    Future<void> pump(WidgetTester tester, List<Task> tasks) async {
      final deadline = DateTime.now().add(const Duration(days: 2));
      container = ProviderContainer(
        overrides: [
          ...repos.providerOverrides,
          upcomingDeadlineTasksProvider.overrideWith(
            (ref) async => [for (final t in tasks) (t, deadline)],
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: UpcomingDeadlinesPopover(onClose: () => closed++),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('shows one task card per deadline task', (tester) async {
      await pump(tester, [
        createTestTask(id: 'a', title: 'Write report'),
        createTestTask(id: 'b', title: 'Pay invoice'),
      ]);

      expect(find.byType(TaskCard), findsNWidgets(2));
      expect(find.text('Write report'), findsOneWidget);
      expect(find.text('Pay invoice'), findsOneWidget);
    });

    testWidgets('renders nothing without tasks', (tester) async {
      await pump(tester, []);

      expect(find.byType(Material), findsOneWidget);
      expect(find.byType(TaskCard), findsNothing);
    });

    testWidgets('start task puts the task in progress for today', (
      tester,
    ) async {
      final task = createTestTask(
        id: 'a',
        title: 'Write report',
        deadline: DateTime.now().add(const Duration(days: 2)),
      );
      await pump(tester, [task]);

      await tester.tap(find.byTooltip('Start task'));
      await tester.pump();

      final updated =
          verify(() => repos.mockTaskRepo.update(captureAny())).captured.single
              as Task;
      final now = DateTime.now();
      expect(updated.id, 'a');
      expect(updated.status, TaskStatus.inProgress);
      expect(updated.scheduledDate, DateTime(now.year, now.month, now.day));
    });

    testWidgets('tapping a task edits it in place and closes', (tester) async {
      await pump(tester, [createTestTask(id: 'a', title: 'Write report')]);

      await tester.tap(find.text('Write report'));
      await tester.pump();

      expect(
        container.read(rightSidebarProvider).activePanel,
        const EditTaskPanel('a'),
      );
      expect(closed, 1);
    });
  });
}
