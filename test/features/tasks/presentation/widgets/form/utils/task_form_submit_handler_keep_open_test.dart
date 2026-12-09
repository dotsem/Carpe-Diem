import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_provider.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_state.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/task_form_values.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/utils/task_form_submit_handler.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/task_test_helpers.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(Task(id: '', title: '', createdAt: DateTime.now()));
  });

  group('TaskFormSubmitHandler keepOpen', () {
    late TestTaskRepositories repos;
    late BuildContext capturedContext;
    late WidgetRef capturedRef;

    setUp(() {
      repos = TestTaskRepositories();
      repos.setupDefaultStubs();
      when(() => repos.mockTaskRepo.insert(any())).thenAnswer((_) async => {});
    });

    Future<void> pumpHarness(WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: repos.providerOverrides,
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) {
                capturedContext = context;
                capturedRef = ref;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<bool> submit(
      WidgetTester tester,
      TaskFormValues values, {
      required bool keepOpen,
    }) async {
      final result = await TaskFormSubmitHandler.submit(
        context: capturedContext,
        ref: capturedRef,
        rawTitle: 'Next',
        description: null,
        values: values,
        initialTask: null,
        keepOpen: keepOpen,
      );
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('keeps the sidebar panel open', (tester) async {
      await pumpHarness(tester);
      capturedRef
          .read(rightSidebarProvider.notifier)
          .open(const AddTaskPanel());

      final result = await submit(
        tester,
        const TaskFormValues(),
        keepOpen: true,
      );

      expect(result, isTrue);
      verify(() => repos.mockTaskRepo.insert(any())).called(1);
      expect(
        capturedRef.read(rightSidebarProvider).activePanel,
        const AddTaskPanel(),
      );
    });

    testWidgets('does not open the parent panel after a subtask', (
      tester,
    ) async {
      await pumpHarness(tester);
      capturedRef
          .read(rightSidebarProvider.notifier)
          .open(const AddTaskPanel(initialParentId: 'parent_1'));

      await submit(
        tester,
        const TaskFormValues(parentId: 'parent_1'),
        keepOpen: true,
      );

      expect(
        capturedRef.read(rightSidebarProvider).activePanel,
        const AddTaskPanel(initialParentId: 'parent_1'),
      );
    });

    testWidgets('still closes the panel by default', (tester) async {
      await pumpHarness(tester);
      capturedRef
          .read(rightSidebarProvider.notifier)
          .open(const AddTaskPanel());

      await submit(tester, const TaskFormValues(), keepOpen: false);

      expect(capturedRef.read(rightSidebarProvider).activePanel, isNull);
    });
  });
}
