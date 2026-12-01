import 'package:carpe_diem/features/common/presentation/widgets/chip/chip.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_hierarchy_node.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_card/parent_group_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/task_test_helpers.dart';

void main() {
  group('tasks', () {
    late TestTaskRepositories repos;

    setUp(() {
      repos = TestTaskRepositories()..setupDefaultStubs();
    });

    Future<void> pumpHeader(WidgetTester tester, Task task) =>
        tester.pumpWidget(
          ProviderScope(
            overrides: repos.providerOverrides,
            child: MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: 800,
                  child: ParentGroupHeader(
                    node: ParentContainerNode(
                      task: task,
                      depth: 0,
                      totalSubtasks: 2,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

    testWidgets('parent header shows its deadline chip', (tester) async {
      final now = DateTime.now();
      await pumpHeader(
        tester,
        Task(
          id: 'p',
          title: 'Parent',
          createdAt: now,
          deadline: DateTime(now.year, now.month, now.day + 3),
        ),
      );

      expect(find.byType(DeadlineChip), findsOneWidget);
      expect(find.text('Due in 3 days'), findsOneWidget);
    });

    testWidgets('parent header without deadline shows no chip', (tester) async {
      await pumpHeader(
        tester,
        Task(id: 'p', title: 'Parent', createdAt: DateTime.now()),
      );

      expect(find.byType(DeadlineChip), findsNothing);
    });
  });
}
