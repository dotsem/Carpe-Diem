import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/filter/data/models/task_filter.dart';
import 'package:carpe_diem/features/filter/presentation/providers/filter_provider.dart';
import 'package:carpe_diem/features/labels/data/models/label.dart';
import 'package:carpe_diem/features/labels/presentation/providers/label_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/backlog_label_tab_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_repositories.dart';

void main() {
  group('backlog_label_tab', () {
    const testLabel1 = Label(id: 'l1', name: 'Work', color: Color(0xFF00FF00));
    const testLabel2 = Label(
      id: 'l2',
      name: 'Personal',
      color: Color(0xFFFF0000),
    );
    final labels = [testLabel1, testLabel2];

    group('BacklogLabelTabState', () {
      test('fromString maps inbox, valid label, and fallback all', () {
        final inbox = BacklogLabelTabState.fromString('inbox');
        expect(inbox.scope, BacklogLabelTabScope.inbox);
        expect(inbox.labelId, isNull);

        final valid = BacklogLabelTabState.fromString(
          'l1',
          validLabelIds: const {'l1', 'l2'},
        );
        expect(valid.scope, BacklogLabelTabScope.label);
        expect(valid.labelId, 'l1');

        final invalid = BacklogLabelTabState.fromString(
          'deleted',
          validLabelIds: const {'l1', 'l2'},
        );
        expect(invalid.scope, BacklogLabelTabScope.all);
        expect(invalid.labelId, isNull);
      });

      test('fromString maps deadlines', () {
        expect(
          BacklogLabelTabState.fromString('deadlines'),
          const BacklogLabelTabState.deadlines(),
        );
      });

      test('backlogTabs orders all, deadlines, labels, inbox', () {
        expect(backlogTabs(labels, hasLabels: true), const [
          BacklogLabelTabState.all(),
          BacklogLabelTabState.deadlines(),
          BacklogLabelTabState.label('l1'),
          BacklogLabelTabState.label('l2'),
          BacklogLabelTabState.inbox(),
        ]);
        expect(backlogTabs(const [], hasLabels: false), const [
          BacklogLabelTabState.all(),
          BacklogLabelTabState.deadlines(),
        ]);
      });

      test('getIndex finds the tab and falls back to all', () {
        final tabs = backlogTabs(labels, hasLabels: true);
        expect(const BacklogLabelTabState.deadlines().getIndex(tabs), 1);
        expect(const BacklogLabelTabState.label('l2').getIndex(tabs), 3);
        expect(const BacklogLabelTabState.inbox().getIndex(tabs), 4);
        expect(
          const BacklogLabelTabState.label('nonexistent').getIndex(tabs),
          0,
        );
      });

      test('deadlines tab matches open tasks with an effective deadline', () {
        const tab = BacklogLabelTabState.deadlines();
        final task = Task(id: 't', title: 't', createdAt: DateTime(2026));
        final deadline = DateTime(2026, 12, 5);
        expect(tab.matches(task, const {}, deadline), isTrue);
        expect(
          tab.matches(
            task.copyWith(status: TaskStatus.done),
            const {},
            deadline,
          ),
          isFalse,
        );
        expect(tab.matches(task, const {}, null), isFalse);
      });
    });

    group('BacklogLabelTabNotifier', () {
      late MockKeyValueRepository mockRepo;
      late MockLabelRepository mockLabelRepo;
      late ProviderContainer container;

      setUp(() {
        mockRepo = MockKeyValueRepository();
        mockLabelRepo = MockLabelRepository();
        when(() => mockRepo.set(any(), any())).thenAnswer((_) async => {});
        when(() => mockRepo.get(any())).thenAnswer((_) async => null);
        when(() => mockLabelRepo.getAll()).thenAnswer((_) async => labels);

        container = ProviderContainer(
          overrides: [
            keyValueRepositoryProvider.overrideWithValue(mockRepo),
            labelRepositoryProvider.overrideWithValue(mockLabelRepo),
          ],
        );
      });

      tearDown(() {
        container.dispose();
      });

      test('initial state is all', () {
        final state = container.read(backlogLabelTabProvider);
        expect(state.scope, BacklogLabelTabScope.all);
        expect(state.labelId, isNull);
      });

      test('select methods update state and auto-persist to repository', () {
        final notifier = container.read(backlogLabelTabProvider.notifier);

        notifier.selectLabel('l1');
        expect(
          container.read(backlogLabelTabProvider).scope,
          BacklogLabelTabScope.label,
        );
        expect(container.read(backlogLabelTabProvider).labelId, 'l1');
        verify(() => mockRepo.set(keyLastActiveTab, 'l1')).called(1);

        notifier.selectInbox();
        expect(
          container.read(backlogLabelTabProvider).scope,
          BacklogLabelTabScope.inbox,
        );
        verify(() => mockRepo.set(keyLastActiveTab, 'inbox')).called(1);

        notifier.selectAll();
        expect(
          container.read(backlogLabelTabProvider).scope,
          BacklogLabelTabScope.all,
        );
        verify(() => mockRepo.set(keyLastActiveTab, 'all')).called(1);
      });

      test('loadLastActiveTab restores valid label tab', () async {
        when(
          () => mockRepo.get(keyLastActiveTab),
        ).thenAnswer((_) async => 'l1');
        await container.read(labelProvider.notifier).loadLabels();

        await container
            .read(backlogLabelTabProvider.notifier)
            .loadLastActiveTab();

        final state = container.read(backlogLabelTabProvider);
        expect(state.scope, BacklogLabelTabScope.label);
        expect(state.labelId, 'l1');
      });

      test('loadLastActiveTab uses all when nothing was stored', () async {
        await container
            .read(backlogLabelTabProvider.notifier)
            .loadLastActiveTab();

        expect(
          container.read(backlogLabelTabProvider).scope,
          BacklogLabelTabScope.all,
        );
      });

      test(
        'loadLastActiveTab falls back to all when label id is invalid',
        () async {
          when(
            () => mockRepo.get(keyLastActiveTab),
          ).thenAnswer((_) async => 'ghost_id');
          await container.read(labelProvider.notifier).loadLabels();

          await container
              .read(backlogLabelTabProvider.notifier)
              .loadLastActiveTab();

          final state = container.read(backlogLabelTabProvider);
          expect(state.scope, BacklogLabelTabScope.all);
        },
      );

      test('deleting active label resets state to all and persists', () async {
        await container.read(labelProvider.notifier).loadLabels();
        container.read(backlogLabelTabProvider.notifier).selectLabel('l1');

        when(
          () => mockLabelRepo.getAll(),
        ).thenAnswer((_) async => [testLabel2]);
        await container.read(labelProvider.notifier).loadLabels();

        final state = container.read(backlogLabelTabProvider);
        expect(state.scope, BacklogLabelTabScope.all);
        verify(
          () => mockRepo.set(keyLastActiveTab, 'all'),
        ).called(greaterThanOrEqualTo(1));
      });

      test('removing every label resets a non-all tab', () async {
        await container.read(labelProvider.notifier).loadLabels();
        container.read(backlogLabelTabProvider.notifier).selectInbox();
        when(() => mockLabelRepo.getAll()).thenAnswer((_) async => []);

        await container.read(labelProvider.notifier).loadLabels();

        expect(
          container.read(backlogLabelTabProvider).scope,
          BacklogLabelTabScope.all,
        );
      });

      test(
        'excluding active label in filter resets state to all and persists',
        () async {
          await container.read(labelProvider.notifier).loadLabels();
          container.read(backlogLabelTabProvider.notifier).selectLabel('l1');

          container
              .read(filterProvider.notifier)
              .setFilter(const TaskFilter(labelIdsExcluded: {'l1'}));

          final state = container.read(backlogLabelTabProvider);
          expect(state.scope, BacklogLabelTabScope.all);
          verify(
            () => mockRepo.set(keyLastActiveTab, 'all'),
          ).called(greaterThanOrEqualTo(1));
        },
      );

      test('incompatible included labels reset label and inbox tabs', () async {
        await container.read(labelProvider.notifier).loadLabels();
        final notifier = container.read(backlogLabelTabProvider.notifier);
        notifier.selectLabel('l1');
        container
            .read(filterProvider.notifier)
            .setFilter(const TaskFilter(labelIdsIncluded: {'l2'}));
        expect(
          container.read(backlogLabelTabProvider).scope,
          BacklogLabelTabScope.all,
        );

        notifier.selectInbox();
        container
            .read(filterProvider.notifier)
            .setFilter(const TaskFilter(labelIdsIncluded: {'l1'}));
        expect(
          container.read(backlogLabelTabProvider).scope,
          BacklogLabelTabScope.all,
        );
      });

      test('persistence failures do not revert tab selection', () async {
        when(() => mockRepo.set(any(), any())).thenThrow(StateError('write'));

        container.read(backlogLabelTabProvider.notifier).selectInbox();
        await Future<void>.delayed(Duration.zero);

        expect(
          container.read(backlogLabelTabProvider).scope,
          BacklogLabelTabScope.inbox,
        );
      });

      test(
        'nextTab cycles forward through all -> deadlines -> l1 -> l2 -> inbox -> all',
        () async {
          await container.read(labelProvider.notifier).loadLabels();
          final notifier = container.read(backlogLabelTabProvider.notifier);

          notifier.nextTab();
          expect(
            container.read(backlogLabelTabProvider).scope,
            BacklogLabelTabScope.deadlines,
          );

          notifier.nextTab();
          expect(
            container.read(backlogLabelTabProvider).scope,
            BacklogLabelTabScope.label,
          );
          expect(container.read(backlogLabelTabProvider).labelId, 'l1');

          notifier.nextTab();
          expect(
            container.read(backlogLabelTabProvider).scope,
            BacklogLabelTabScope.label,
          );
          expect(container.read(backlogLabelTabProvider).labelId, 'l2');

          notifier.nextTab();
          expect(
            container.read(backlogLabelTabProvider).scope,
            BacklogLabelTabScope.inbox,
          );

          notifier.nextTab();
          expect(
            container.read(backlogLabelTabProvider).scope,
            BacklogLabelTabScope.all,
          );
        },
      );

      test(
        'prevTab cycles backward through all -> inbox -> l2 -> l1 -> deadlines -> all',
        () async {
          await container.read(labelProvider.notifier).loadLabels();
          final notifier = container.read(backlogLabelTabProvider.notifier);

          notifier.prevTab();
          expect(
            container.read(backlogLabelTabProvider).scope,
            BacklogLabelTabScope.inbox,
          );

          notifier.prevTab();
          expect(
            container.read(backlogLabelTabProvider).scope,
            BacklogLabelTabScope.label,
          );
          expect(container.read(backlogLabelTabProvider).labelId, 'l2');

          notifier.prevTab();
          expect(
            container.read(backlogLabelTabProvider).scope,
            BacklogLabelTabScope.label,
          );
          expect(container.read(backlogLabelTabProvider).labelId, 'l1');

          notifier.prevTab();
          expect(
            container.read(backlogLabelTabProvider).scope,
            BacklogLabelTabScope.deadlines,
          );

          notifier.prevTab();
          expect(
            container.read(backlogLabelTabProvider).scope,
            BacklogLabelTabScope.all,
          );
        },
      );

      test('nextTab only visits labels included by the filter', () async {
        await container.read(labelProvider.notifier).loadLabels();
        container
            .read(filterProvider.notifier)
            .setFilter(const TaskFilter(labelIdsIncluded: {'l2'}));
        final notifier = container.read(backlogLabelTabProvider.notifier);

        notifier
          ..nextTab()
          ..nextTab();

        expect(container.read(backlogLabelTabProvider).labelId, 'l2');
      });

      test('without labels nextTab toggles all and deadlines', () {
        when(() => mockLabelRepo.getAll()).thenAnswer((_) async => []);
        final notifier = container.read(backlogLabelTabProvider.notifier);

        notifier.nextTab();
        expect(
          container.read(backlogLabelTabProvider),
          const BacklogLabelTabState.deadlines(),
        );
        verify(() => mockRepo.set(keyLastActiveTab, 'deadlines')).called(1);

        notifier.nextTab();
        expect(
          container.read(backlogLabelTabProvider),
          const BacklogLabelTabState.all(),
        );
      });

      test('removing every label keeps the deadlines tab', () async {
        await container.read(labelProvider.notifier).loadLabels();
        container.read(backlogLabelTabProvider.notifier).selectDeadlines();
        when(() => mockLabelRepo.getAll()).thenAnswer((_) async => []);

        await container.read(labelProvider.notifier).loadLabels();

        expect(
          container.read(backlogLabelTabProvider).scope,
          BacklogLabelTabScope.deadlines,
        );
      });

      test('nextTab skips labels excluded by filter', () async {
        await container.read(labelProvider.notifier).loadLabels();
        container
            .read(filterProvider.notifier)
            .setFilter(const TaskFilter(labelIdsExcluded: {'l1'}));
        final notifier = container.read(backlogLabelTabProvider.notifier);

        notifier
          ..nextTab()
          ..nextTab();
        expect(
          container.read(backlogLabelTabProvider).scope,
          BacklogLabelTabScope.label,
        );
        expect(container.read(backlogLabelTabProvider).labelId, 'l2');
      });
    });
  });
}
