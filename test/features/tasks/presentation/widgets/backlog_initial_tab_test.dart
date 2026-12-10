import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_provider.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_state.dart';
import 'package:carpe_diem/features/labels/data/models/label.dart';
import 'package:carpe_diem/features/labels/presentation/providers/label_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/backlog_label_tab_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/screens/backlog_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/task_test_helpers.dart';

void main() {
  group('BacklogScreen initialTab', () {
    late TestTaskRepositories repos;
    late ProviderContainer container;

    setUp(() async {
      repos = TestTaskRepositories()..setupDefaultStubs();
      when(repos.mockLabelRepo.getAll).thenAnswer(
        (_) async => [const Label(id: 'l1', name: 'Work', color: Colors.red)],
      );
      container = repos.createContainer();
      addTearDown(container.dispose);
      await container.read(labelProvider.notifier).loadLabels();
    });

    Future<void> openWith(
      WidgetTester tester,
      String? initialTab, {
      String? initialTaskId,
    }) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: BacklogScreen(
                initialTab: initialTab,
                initialTaskId: initialTaskId,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('selects an existing label', (tester) async {
      await openWith(tester, 'l1');

      expect(
        container.read(backlogLabelTabProvider),
        const BacklogLabelTabState.label('l1'),
      );
    });

    testWidgets('selects the deadlines tab', (tester) async {
      await openWith(tester, 'deadlines');

      expect(
        container.read(backlogLabelTabProvider),
        const BacklogLabelTabState.deadlines(),
      );
    });

    testWidgets('falls back to all for an unknown label', (tester) async {
      container.read(backlogLabelTabProvider.notifier).selectInbox();

      await openWith(tester, 'deleted-label');

      expect(
        container.read(backlogLabelTabProvider),
        const BacklogLabelTabState.all(),
      );
    });

    testWidgets('keeps the current tab without an initialTab', (tester) async {
      container.read(backlogLabelTabProvider.notifier).selectLabel('l1');

      await openWith(tester, null);

      expect(
        container.read(backlogLabelTabProvider),
        const BacklogLabelTabState.label('l1'),
      );
    });

    testWidgets('opens the edit sidebar for an initialTaskId', (tester) async {
      await openWith(tester, 'deadlines', initialTaskId: 't-1');

      expect(
        container.read(rightSidebarProvider).activePanel,
        const EditTaskPanel('t-1'),
      );
    });

    testWidgets('leaves the sidebar closed without one', (tester) async {
      await openWith(tester, 'deadlines');

      expect(container.read(rightSidebarProvider).activePanel, isNull);
    });
  });
}
