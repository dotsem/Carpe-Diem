import 'dart:async';

import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/selected_date_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_state.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/context_menu/widgets/context_menu_date_items.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/dialogs/cascade_schedule_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/mock_repositories.dart';
import '../../../../helpers/task_test_helpers.dart';
import '../../../../helpers/widget_test_notifiers.dart';

void main() {
  testWidgets('rescheduling uses the viewed date and offers subtask choices', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    final viewedDate = DateTime(now.year, now.month + 2, 0);
    final parent = createTestTask(id: 'parent', scheduledDate: now);
    final child = createTestTask(parentId: parent.id);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskRepositoryProvider.overrideWithValue(MockTaskRepository()),
          taskProvider.overrideWith(
            () => TestTaskNotifier(
              TaskState(currentDate: now, tasks: [parent, child]),
            ),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () {
                  ref.read(selectedDateProvider.notifier).select(viewedDate);
                  unawaited(
                    showMenu<void>(
                      context: context,
                      position: RelativeRect.fill,
                      constraints: const BoxConstraints(maxWidth: 420),
                      items: buildDateScheduleItems(context, ref, parent, null),
                    ),
                  );
                },
                child: const Text('Open task menu'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open task menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reschedule for Next Day'));
    await tester.pumpAndSettle();

    final dialog = tester.widget<CascadeScheduleDialog>(
      find.byType(CascadeScheduleDialog),
    );
    expect(dialog.targetDate, DateTime(viewedDate.year, viewedDate.month + 1));
    expect(
      find.widgetWithText(OutlinedButton, 'reschedule parent only'),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilledButton, 'reschedule all'), findsOneWidget);
  });
}
