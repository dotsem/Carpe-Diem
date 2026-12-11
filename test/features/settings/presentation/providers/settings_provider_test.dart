import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/filter/data/models/task_filter.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/constants/settings_constants.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_repositories.dart';

void main() {
  group('settings', () {
    late MockKeyValueRepository mockRepo;
    late ProviderContainer container;

    setUp(() {
      mockRepo = MockKeyValueRepository();
      container = ProviderContainer(
        overrides: [keyValueRepositoryProvider.overrideWithValue(mockRepo)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('should initialize with default empty settings state', () {
      final state = container.read(settingsProvider);
      expect(state.get(Settings.compactMode), isFalse);
      expect(state.get(Settings.themeMode), equals(ThemeMode.system));
      expect(
        state.get(Settings.rightPanelPresentation),
        equals(RightPanelPresentation.overlay),
      );
    });

    test('should load settings from repository into state', () async {
      when(() => mockRepo.getAll()).thenAnswer(
        (_) async => {
          'theme_mode': 'dark',
          'compact_mode': 'true',
          'right_panel_presentation': 'docked',
        },
      );

      await container.read(settingsProvider.notifier).loadSettings();

      final state = container.read(settingsProvider);
      expect(state.get(Settings.themeMode), equals(ThemeMode.dark));
      expect(state.get(Settings.compactMode), isTrue);
      expect(
        state.get(Settings.rightPanelPresentation),
        equals(RightPanelPresentation.docked),
      );
      verify(() => mockRepo.getAll()).called(1);
    });

    test(
      'should update setting in repository and trigger state mutation',
      () async {
        when(() => mockRepo.set(any(), any())).thenAnswer((_) async => {});

        final notifier = container.read(settingsProvider.notifier);
        await notifier.set(Settings.themeMode, ThemeMode.light);

        final state = container.read(settingsProvider);
        expect(state.get(Settings.themeMode), equals(ThemeMode.light));
        verify(() => mockRepo.set('theme_mode', 'light')).called(1);

        await notifier.set(
          Settings.rightPanelPresentation,
          RightPanelPresentation.docked,
        );
        expect(
          container.read(settingsProvider).get(Settings.rightPanelPresentation),
          equals(RightPanelPresentation.docked),
        );
        verify(
          () => mockRepo.set('right_panel_presentation', 'docked'),
        ).called(1);
      },
    );

    test('falls back to defaults when loading fails', () async {
      when(
        () => mockRepo.getAll(),
      ).thenThrow(StateError('database unavailable'));

      await container.read(settingsProvider.notifier).loadSettings();

      expect(
        container.read(settingsProvider).get(Settings.themeMode),
        ThemeMode.system,
      );
    });

    test(
      'updates every supported setting and deletes default project',
      () async {
        when(() => mockRepo.set(any(), any())).thenAnswer((_) async {});
        when(() => mockRepo.delete(any())).thenAnswer((_) async {});
        final notifier = container.read(settingsProvider.notifier);

        await notifier.set(Settings.maxPlanningDays, 14);
        await notifier.set(Settings.firstDayOfWeek, DateTime.sunday);
        await notifier.set(Settings.taskCompletionDelay, 9);
        await notifier.set(Settings.inheritParentDeadline, false);
        await notifier.set(Settings.prioritizeDeadlines, false);
        await notifier.set(Settings.prioritizeOverdue, true);
        await notifier.set(Settings.inheritProjectDeadline, true);
        await notifier.set(Settings.taskGradientWidth, 0.75);
        await notifier.set(Settings.compactMode, true);
        await notifier.set(Settings.showDescriptionOnCard, false);
        await notifier.set(Settings.defaultProjectId, 'project');
        await notifier.set(Settings.historyRetention, 30);
        await notifier.set(Settings.defaultStatsPeriod, 'monthly');
        await notifier.set(Settings.showActiveProjectsOnly, true);
        await notifier.set(Settings.enableRandomTask, true);
        await notifier.set(
          Settings.filterInteractionMethod,
          FilterInteractionMethod.leftRightClick,
        );
        await notifier.set(Settings.persistentFilter, true);
        await notifier.set(Settings.tagAbsorption, Absorption.replace);
        await notifier.set(Settings.keepTagsInTitle, false);
        await notifier.set(Settings.showHashtagInTitle, true);
        await notifier.set(Settings.reviewState, true);
        await notifier.set(Settings.animationsEnabled, false);

        final state = container.read(settingsProvider);
        expect(state.get(Settings.maxPlanningDays), 14);
        expect(state.get(Settings.firstDayOfWeek), DateTime.sunday);
        expect(state.get(Settings.taskCompletionDelay), 9);
        expect(state.get(Settings.inheritParentDeadline), isFalse);
        expect(state.get(Settings.prioritizeDeadlines), isFalse);
        expect(state.get(Settings.prioritizeOverdue), isTrue);
        expect(state.get(Settings.inheritProjectDeadline), isTrue);
        expect(state.get(Settings.taskGradientWidth), 0.75);
        expect(state.get(Settings.compactMode), isTrue);
        expect(state.get(Settings.showDescriptionOnCard), isFalse);
        expect(state.get(Settings.defaultProjectId), 'project');
        expect(state.get(Settings.historyRetention), 30);
        expect(state.get(Settings.defaultStatsPeriod), 'monthly');
        expect(state.get(Settings.showActiveProjectsOnly), isTrue);
        expect(state.get(Settings.enableRandomTask), isTrue);
        expect(
          state.get(Settings.filterInteractionMethod),
          FilterInteractionMethod.leftRightClick,
        );
        expect(state.get(Settings.persistentFilter), isTrue);
        expect(state.get(Settings.tagAbsorption), Absorption.replace);
        expect(state.get(Settings.keepTagsInTitle), isFalse);
        expect(state.get(Settings.showHashtagInTitle), isTrue);
        expect(state.get(Settings.reviewState), isTrue);
        expect(state.get(Settings.animationsEnabled), isFalse);

        await notifier.set(Settings.defaultProjectId, null);
        expect(
          container.read(settingsProvider).get(Settings.defaultProjectId),
          isNull,
        );
        verify(() => mockRepo.delete(Settings.defaultProjectId.key)).called(1);
      },
    );
  });
}
