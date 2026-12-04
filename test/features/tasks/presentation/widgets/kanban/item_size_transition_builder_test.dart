import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/kanban/kanban_board.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/kanban/kanban_column.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/task_test_helpers.dart';

class _TestSettingsNotifier extends SettingsNotifier {
  @override
  SettingsState build() => const SettingsState({});
}

void main() {
  group('tasks', () {
    late TestTaskRepositories repos;

    setUp(() {
      repos = TestTaskRepositories();
      repos.setupDefaultStubs();
    });

    Widget board(double width) => ProviderScope(
      overrides: [
        ...repos.providerOverrides,
        settingsProvider.overrideWith(_TestSettingsNotifier.new),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: KanbanBoard(
                tasks: [createTestTask(id: 'd', status: TaskStatus.done)],
                onStatusChange: (_, _) {},
                onContextMenu: (_, _, _) {},
                onEdit: (_) {},
              ),
            ),
          ),
        ),
      ),
    );

    double columnWidth(WidgetTester tester, int index) =>
        tester.getSize(find.byType(KanbanColumn).at(index)).width;

    testWidgets('done column follows board resizes without lagging', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(board(1200));
      await tester.pumpAndSettle();

      await tester.pumpWidget(board(1000));
      await tester.pump();

      expect(columnWidth(tester, 2), columnWidth(tester, 0));
    });
  });
}
