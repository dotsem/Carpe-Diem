import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/utils/task_form_delete_handler.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/task_test_helpers.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(Task(id: '', title: '', createdAt: DateTime.now()));
  });

  group('TaskFormDeleteHandler', () {
    late TestTaskRepositories repos;

    setUp(() {
      repos = TestTaskRepositories();
      repos.setupDefaultStubs();
    });

    testWidgets('confirming pops only the dialog, not the page below', (
      tester,
    ) async {
      final task = createTestTask();
      when(
        () => repos.mockTaskRepo.getById(task.id),
      ).thenAnswer((_) async => task);

      await tester.pumpWidget(
        ProviderScope(
          overrides: repos.providerOverrides,
          child: MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Consumer(
                      builder: (context, ref, _) => TextButton(
                        onPressed: () => TaskFormDeleteHandler.confirmAndDelete(
                          context: context,
                          ref: ref,
                          task: task,
                        ),
                        child: const Text('form page'),
                      ),
                    ),
                  ),
                ),
                child: const Text('home'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('form page'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('form page'), findsOneWidget);
    });
  });
}
