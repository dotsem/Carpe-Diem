import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/tags/data/models/tag.dart';
import 'package:carpe_diem/features/tags/presentation/providers/tag_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fake_unit_of_work.dart';
import '../../../../helpers/mock_repositories.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(const Tag(id: '', name: ''));
    registerFallbackValue(Icons.add);
  });

  group('tags', () {
    late MockTagRepository mockRepo;
    late MockProjectRepository mockProjectRepo;
    late MockTaskRepository mockTaskRepo;
    late MockHistoryRepository mockHistoryRepo;
    late MockKeyValueRepository mockSettingsRepo;
    late MockTagIconRepository mockTagIconRepo;
    late ProviderContainer container;

    setUp(() {
      mockRepo = MockTagRepository();
      mockProjectRepo = MockProjectRepository();
      mockTaskRepo = MockTaskRepository();
      mockHistoryRepo = MockHistoryRepository();
      mockSettingsRepo = MockKeyValueRepository();
      mockTagIconRepo = MockTagIconRepository();

      when(() => mockRepo.repositoryName).thenReturn('tags');
      when(() => mockProjectRepo.getAll()).thenAnswer((_) async => []);
      when(
        () => mockTaskRepo.getAll(
          prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
        ),
      ).thenAnswer((_) async => []);
      when(
        () => mockTaskRepo.getByDate(
          any(),
          prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
        ),
      ).thenAnswer((_) async => []);
      when(() => mockTaskRepo.getOverdue(any())).thenAnswer((_) async => []);
      when(
        () => mockTaskRepo.getUnscheduled(
          prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
        ),
      ).thenAnswer((_) async => []);
      when(() => mockSettingsRepo.getAll()).thenAnswer((_) async => {});
      when(() => mockTagIconRepo.getAllIconDatas()).thenAnswer((_) async => {});
      when(
        () => mockTagIconRepo.deleteIconDataForTag(any()),
      ).thenAnswer((_) async => {});
      when(
        () => mockTagIconRepo.setIconDataForTag(any(), any()),
      ).thenAnswer((_) async => {});

      container = ProviderContainer(
        overrides: [
          unitOfWorkProvider.overrideWithValue(FakeUnitOfWork()),
          tagRepositoryProvider.overrideWithValue(mockRepo),
          projectRepositoryProvider.overrideWithValue(mockProjectRepo),
          taskRepositoryProvider.overrideWithValue(mockTaskRepo),
          historyRepositoryProvider.overrideWithValue(mockHistoryRepo),
          keyValueRepositoryProvider.overrideWithValue(mockSettingsRepo),
          tagIconRepositoryProvider.overrideWithValue(mockTagIconRepo),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test(
      'should initialize with empty state and load tags successfully',
      () async {
        final initial = container.read(tagProvider);
        expect(initial.tags, isEmpty);
        expect(initial.isLoading, isFalse);

        const dummyTag = Tag(id: 't1', name: 'urgent');
        when(() => mockRepo.getAll()).thenAnswer((_) async => [dummyTag]);

        await container.read(tagProvider.notifier).loadTags();

        final updated = container.read(tagProvider);
        expect(updated.tags.length, equals(1));
        expect(updated.tags.first.id, equals('t1'));
        verify(() => mockRepo.getAll()).called(1);
      },
    );

    test('should add tag, call insert, and trigger reload', () async {
      when(() => mockRepo.insert(any())).thenAnswer((_) async => {});
      when(() => mockRepo.getAll()).thenAnswer((_) async => []);

      final tag = await container.read(tagProvider.notifier).addTag('work');

      expect(tag.name, equals('work'));
      verify(() => mockRepo.insert(any())).called(1);
      verify(() => mockRepo.getAll()).called(1);
    });

    test(
      'adds an icon, supports state lookup, and exposes notifier lookup',
      () async {
        when(() => mockRepo.insert(any())).thenAnswer((_) async {});
        when(() => mockRepo.getAll()).thenAnswer((_) async => []);
        final notifier = container.read(tagProvider.notifier);

        final tag = await notifier.addTag('bug', icon: Icons.bug_report);

        verify(
          () => mockTagIconRepo.setIconDataForTag('bug', Icons.bug_report),
        ).called(1);
        expect(
          const TagState(
            tags: [Tag(id: 'id', name: 'Name')],
          ).getById('id')?.name,
          'Name',
        );
        expect(const TagState().getById(null), isNull);
        expect(notifier.getById(null), isNull);
        expect(notifier.getById(tag.id), isNull);
      },
    );

    test('missing tags make update and delete no-ops', () async {
      when(() => mockRepo.getById('missing')).thenAnswer((_) async => null);
      when(() => mockRepo.getAll()).thenAnswer((_) async => []);
      final notifier = container.read(tagProvider.notifier);

      await notifier.updateTag(const Tag(id: 'missing', name: 'Missing'));
      await notifier.deleteTag('missing');

      verifyNever(() => mockRepo.update(any()));
      verifyNever(() => mockRepo.delete(any()));
    });

    test('should update tag, call update, and trigger reload', () async {
      const tag = Tag(id: 't1', name: 'work');
      when(() => mockRepo.getById('t1')).thenAnswer((_) async => tag);
      when(() => mockRepo.update(any())).thenAnswer((_) async => {});
      when(() => mockRepo.getAll()).thenAnswer((_) async => [tag]);

      await container
          .read(tagProvider.notifier)
          .updateTag(tag.copyWith(name: 'work-updated'));

      verify(() => mockRepo.update(any())).called(1);
      verify(() => mockRepo.getAll()).called(1);
    });

    test('should delete tag, call delete, and trigger reload', () async {
      const tag = Tag(id: 't1', name: 'work');
      when(() => mockRepo.getById('t1')).thenAnswer((_) async => tag);
      when(() => mockRepo.delete('t1')).thenAnswer((_) async => {});
      when(() => mockRepo.getAll()).thenAnswer((_) async => []);

      await container.read(tagProvider.notifier).deleteTag('t1');

      verify(() => mockRepo.delete('t1')).called(1);
      verify(() => mockRepo.getAll()).called(1);
    });
  });
}
