import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_provider.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_state.dart';
import 'package:carpe_diem/features/common/presentation/shortcuts/app_shortcuts.dart';
import 'package:carpe_diem/features/tags/data/models/tag.dart';
import 'package:carpe_diem/features/tags/presentation/providers/tag_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/task_form_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/task_test_helpers.dart';

const _createMoreTooltip = 'Create & add another (Ctrl+Shift+Enter)';

void main() {
  setUpAll(() {
    registerFallbackValue(Task(id: '', title: '', createdAt: DateTime.now()));
  });

  group('create more', () {
    late TestTaskRepositories repos;

    setUp(() {
      repos = TestTaskRepositories();
      repos.setupDefaultStubs();
      when(() => repos.mockTaskRepo.insert(any())).thenAnswer((_) async => {});
    });

    Widget buildPanel({
      Task? initialTask,
      String? initialProjectId,
      String? initialParentId,
      DateTime? initialDate,
      List<String>? initialLabelIds,
    }) {
      return ProviderScope(
        overrides: repos.providerOverrides,
        child: MaterialApp(
          home: Scaffold(
            body: TaskFormPanel(
              initialTask: initialTask,
              initialProjectId: initialProjectId,
              initialParentId: initialParentId,
              initialDate: initialDate,
              initialLabelIds: initialLabelIds,
            ),
          ),
        ),
      );
    }

    String titleText(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField).first).controller!.text;

    String descriptionText(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text;

    List<Task> insertedTasks() => verify(
      () => repos.mockTaskRepo.insert(captureAny()),
    ).captured.cast<Task>();

    Future<void> createMoreWithShortcut(WidgetTester tester) async {
      await simulateKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await simulateKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(AppKeyBindings.enter);
      await simulateKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await simulateKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }

    Future<void> createMoreWithButton(WidgetTester tester) async {
      await tester.tap(find.byTooltip(_createMoreTooltip));
      await tester.pumpAndSettle();
    }

    testWidgets('button is shown when creating, not when editing', (
      tester,
    ) async {
      await tester.pumpWidget(buildPanel());
      await tester.pumpAndSettle();
      expect(find.byTooltip(_createMoreTooltip), findsOneWidget);
      expect(find.byTooltip('Create Task (Ctrl+Enter)'), findsOneWidget);

      await tester.pumpWidget(
        buildPanel(initialTask: createTestTask(title: 'Existing')),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip(_createMoreTooltip), findsNothing);
    });

    for (final (name, trigger)
        in <(String, Future<void> Function(WidgetTester))>[
          ('button', createMoreWithButton),
          ('Ctrl+Shift+Enter', createMoreWithShortcut),
        ]) {
      testWidgets('$name creates the task and resets the form for the next', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildPanel(
            initialProjectId: 'p1',
            initialDate: DateTime(2026, 5, 5),
            initialLabelIds: const ['l1'],
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'First');
        await tester.enterText(find.byType(TextField).at(1), 'Some details');
        await simulateKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(AppKeyBindings.digit4);
        await simulateKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();

        await trigger(tester);

        expect(titleText(tester), isEmpty);
        expect(descriptionText(tester), isEmpty);

        await tester.enterText(find.byType(TextField).first, 'Second');
        await tester.tap(find.text('Create Task'));
        await tester.pumpAndSettle();

        final tasks = insertedTasks();
        expect(tasks.map((t) => t.title), ['First', 'Second']);
        expect(tasks.first.isUrgent, isTrue);
        expect(tasks.last.isUrgent, isFalse);
        expect(tasks.last.projectId, 'p1');
        expect(tasks.last.scheduledDate, DateTime(2026, 5, 5));
        expect(tasks.last.labelIds, ['l1']);
        expect(tasks.last.deadline, isNull);
        expect(tasks.last.blockedById, isNull);
      });
    }

    testWidgets('keeps the parent and the sidebar for the next subtask', (
      tester,
    ) async {
      late WidgetRef capturedRef;
      await tester.pumpWidget(
        ProviderScope(
          overrides: repos.providerOverrides,
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  capturedRef = ref;
                  return const TaskFormPanel(initialParentId: 'parent_1');
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Sibling one');
      await createMoreWithButton(tester);
      await tester.enterText(find.byType(TextField).first, 'Sibling two');
      await tester.tap(find.text('Create Task'));
      await tester.pumpAndSettle();

      final tasks = insertedTasks();
      expect(tasks.map((t) => t.parentId), ['parent_1', 'parent_1']);
      expect(
        capturedRef.read(rightSidebarProvider).activePanel,
        equals(const EditTaskPanel('parent_1')),
      );
    });

    testWidgets('empty title shows the error and creates nothing', (
      tester,
    ) async {
      await tester.pumpWidget(buildPanel());
      await tester.pumpAndSettle();

      await createMoreWithButton(tester);

      expect(find.text('Task name is required'), findsOneWidget);
      verifyNever(() => repos.mockTaskRepo.insert(any()));
    });

    testWidgets('cancelling the new tag prompt resets nothing', (tester) async {
      await tester.pumpWidget(buildPanel());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Plan #fresh ');
      await tester.pumpAndSettle();
      await createMoreWithButton(tester);
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();

      expect(titleText(tester), 'Plan #fresh ');
      verifyNever(() => repos.mockTaskRepo.insert(any()));
    });

    testWidgets('a tag typed in the title does not carry to the next task', (
      tester,
    ) async {
      when(
        repos.mockTagRepo.getAll,
      ).thenAnswer((_) async => [const Tag(id: 'tag1', name: 'work')]);

      await tester.pumpWidget(buildPanel());
      await ProviderScope.containerOf(
        tester.element(find.byType(TaskFormPanel)),
      ).read(tagProvider.notifier).loadTags();
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Plan #work ');
      await tester.pumpAndSettle();
      await createMoreWithButton(tester);

      await tester.enterText(find.byType(TextField).first, 'Next');
      await tester.tap(find.text('Create Task'));
      await tester.pumpAndSettle();

      final tasks = insertedTasks();
      expect(tasks.first.tagIds, ['tag1']);
      expect(tasks.last.tagIds, isEmpty);
    });

    testWidgets('Ctrl+Shift+Enter does nothing when editing', (tester) async {
      when(() => repos.mockTaskRepo.update(any())).thenAnswer((_) async => {});
      await tester.pumpWidget(
        buildPanel(initialTask: createTestTask(title: 'Existing')),
      );
      await tester.pumpAndSettle();

      await createMoreWithShortcut(tester);

      verifyNever(() => repos.mockTaskRepo.update(any()));
      verifyNever(() => repos.mockTaskRepo.insert(any()));
    });
  });
}
