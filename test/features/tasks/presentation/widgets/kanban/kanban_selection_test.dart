import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/kanban/kanban_board.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/kanban/kanban_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/task_test_helpers.dart';

void main() {
  group('kanban selection', () {
    late TestTaskRepositories repos;
    final a = createTestTask(id: 'a', title: 'Task A', sortOrder: 'a1');
    final b = createTestTask(
      id: 'b',
      title: 'Task B',
      status: TaskStatus.inProgress,
      sortOrder: 'a2',
    );
    final c = createTestTask(
      id: 'c',
      title: 'Task C',
      status: TaskStatus.done,
      sortOrder: 'a0',
    );
    final d = createTestTask(
      id: 'd',
      title: 'Task D',
      status: TaskStatus.done,
      sortOrder: 'a5',
    );

    setUp(() {
      repos = TestTaskRepositories()..setupDefaultStubs();
    });

    Future<void> pumpBoard(
      WidgetTester tester, {
      Set<String> selected = const {},
      ValueChanged<Task>? onSelected,
      ValueChanged<Task>? onEdit,
      void Function(Map<String, String>, TaskStatus)? onBulkMove,
    }) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        ProviderScope(
          overrides: repos.providerOverrides,
          child: MaterialApp(
            home: Scaffold(
              body: KanbanBoard(
                tasks: [a, b, c, d],
                onStatusChange: (_, _) {},
                onContextMenu: (_, _, _) {},
                onEdit: onEdit ?? (_) {},
                selectedTaskIds: selected,
                onSelectedChanged: onSelected,
                onBulkMove: onBulkMove,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('ctrl-click selects, plain click edits', (tester) async {
      final selected = <String>[];
      final edited = <String>[];
      await pumpBoard(
        tester,
        onSelected: (t) => selected.add(t.id),
        onEdit: (t) => edited.add(t.id),
      );

      await tester.tap(find.text('Task A'));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.tap(find.text('Task B'));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);

      expect(edited, ['a']);
      expect(selected, ['b']);
      expect(find.byType(Checkbox), findsNothing);
    });

    testWidgets('while selecting, cards show checkboxes and clicks toggle', (
      tester,
    ) async {
      final selected = <String>[];
      final edited = <String>[];
      await pumpBoard(
        tester,
        selected: {'a'},
        onSelected: (t) => selected.add(t.id),
        onEdit: (t) => edited.add(t.id),
      );

      expect(find.byType(Checkbox), findsNWidgets(4));
      await tester.tap(find.text('Task C'));

      expect(selected, ['c']);
      expect(edited, isEmpty);
    });

    testWidgets(
      'a block drop ranks the visible selection from several columns in board order',
      (tester) async {
        late Map<String, String> ranks;
        late TaskStatus status;
        await pumpBoard(
          tester,
          selected: {'b', 'a', 'hidden'},
          onBulkMove: (r, s) {
            ranks = r;
            status = s;
          },
        );

        final scope = tester.widget<KanbanScope>(find.byType(KanbanScope));
        expect(scope.movesBlock(a), isTrue);
        scope.onBlockDrop!(a, TaskStatus.done, 'a3');

        expect(status, TaskStatus.done);
        expect(ranks.keys, ['a', 'b']);
        expect(ranks['a']!.compareTo('a0'), greaterThan(0));
        expect(ranks['a']!.compareTo(ranks['b']!), lessThan(0));
        expect(ranks['b']!.compareTo('a5'), lessThan(0));
      },
    );
  });
}
