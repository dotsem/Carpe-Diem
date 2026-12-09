import 'package:carpe_diem/features/tasks/data/models/task_placement.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/task_form_values.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/task_test_helpers.dart';

void main() {
  group('TaskFormValues.fromTask', () {
    test('copies the entered fields', () {
      final task = createTestTask(
        scheduledDate: DateTime(2026, 1, 2),
        deadline: DateTime(2026, 1, 9),
        projectId: 'p1',
        blockedById: 'b1',
        parentId: 'parent',
        labelIds: const ['l1'],
        tagIds: const ['t1'],
      );

      final values = TaskFormValues.fromTask(task);

      expect(values.scheduledDate, DateTime(2026, 1, 2));
      expect(values.deadline, DateTime(2026, 1, 9));
      expect(values.projectId, 'p1');
      expect(values.blockedById, 'b1');
      expect(values.parentId, 'parent');
      expect(values.labelIds, ['l1']);
      expect(values.tagIds, ['t1']);
    });

    test('urgent task maps to urgent placement', () {
      final values = TaskFormValues.fromTask(createTestTask(isUrgent: true));

      expect(values.placement, TaskPlacement.urgent);
    });

    test('non-urgent task keeps placement null (unchanged)', () {
      final values = TaskFormValues.fromTask(createTestTask());

      expect(values.placement, isNull);
    });
  });

  group('TaskFormValues.toDraft', () {
    test('null placement defaults to bottom', () {
      final draft = const TaskFormValues().toDraft('Title', null);

      expect(draft.placement, TaskPlacement.bottom);
    });

    test('passes the fields and the given title and description through', () {
      final values = TaskFormValues(
        scheduledDate: DateTime(2026, 1, 2),
        deadline: DateTime(2026, 1, 9),
        projectId: 'p1',
        blockedById: 'b1',
        parentId: 'parent',
        labelIds: const ['l1'],
        tagIds: const ['t1'],
        placement: TaskPlacement.top,
      );

      final draft = values.toDraft('Title', 'Desc');

      expect(draft.title, 'Title');
      expect(draft.description, 'Desc');
      expect(draft.scheduledDate, DateTime(2026, 1, 2));
      expect(draft.deadline, DateTime(2026, 1, 9));
      expect(draft.projectId, 'p1');
      expect(draft.blockedById, 'b1');
      expect(draft.parentId, 'parent');
      expect(draft.labelIds, ['l1']);
      expect(draft.tagIds, ['t1']);
      expect(draft.placement, TaskPlacement.top);
    });
  });

  group('TaskFormValues.inheritable', () {
    final full = TaskFormValues(
      scheduledDate: DateTime(2026, 1, 2),
      deadline: DateTime(2026, 1, 9),
      projectId: 'p1',
      blockedById: 'b1',
      parentId: 'parent',
      labelIds: const ['l1'],
      tagIds: const ['t1'],
      placement: TaskPlacement.urgent,
    );

    test('keeps project, parent, labels and scheduled date', () {
      final next = full.inheritable();

      expect(next.projectId, 'p1');
      expect(next.parentId, 'parent');
      expect(next.labelIds, ['l1']);
      expect(next.scheduledDate, DateTime(2026, 1, 2));
    });

    test('resets deadline, blocker, tags and placement', () {
      final next = full.inheritable();

      expect(next.deadline, isNull);
      expect(next.blockedById, isNull);
      expect(next.tagIds, isEmpty);
      expect(next.placement, TaskPlacement.bottom);
    });
  });
}
