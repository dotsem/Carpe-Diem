import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/history/data/models/history_overview.dart';
import 'package:carpe_diem/features/history/presentation/providers/history_insights_provider.dart';
import 'package:carpe_diem/features/history/presentation/providers/history_list_provider.dart';
import 'package:carpe_diem/features/projects/data/models/project.dart';
import 'package:carpe_diem/features/projects/presentation/providers/project_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_repositories.dart';

void main() {
  late MockHistoryRepository history;
  late MockHistoryInsightsRepository insights;
  late MockProjectRepository projects;
  late MockKeyValueRepository settings;
  late ProviderContainer container;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() async {
    history = MockHistoryRepository();
    insights = MockHistoryInsightsRepository();
    projects = MockProjectRepository();
    settings = MockKeyValueRepository();
    when(() => settings.getAll()).thenAnswer((_) async => {});
    when(() => projects.getAll()).thenAnswer(
      (_) async => [
        Project(
          id: 'active',
          name: 'Active',
          color: Colors.blue,
          createdAt: DateTime(2026),
        ),
        Project(
          id: 'inactive',
          name: 'Inactive',
          color: Colors.grey,
          isActive: false,
          createdAt: DateTime(2026),
        ),
      ],
    );
    container = ProviderContainer(
      overrides: [
        historyRepositoryProvider.overrideWithValue(history),
        historyInsightsRepositoryProvider.overrideWithValue(insights),
        projectRepositoryProvider.overrideWithValue(projects),
        keyValueRepositoryProvider.overrideWithValue(settings),
      ],
    );
    await container.read(projectProvider.notifier).loadProjects();
  });

  tearDown(() => container.dispose());

  void stubInsights({DateTime? trackingSince}) {
    when(
      () => history.getFirstCompletedDate(),
    ).thenAnswer((_) async => DateTime(2025));
    when(() => insights.getCompletionsSince(any())).thenAnswer(
      (_) async => [
        (projectId: 'active', completedAt: DateTime.now()),
        (projectId: 'inactive', completedAt: DateTime.now()),
      ],
    );
    when(() => insights.getCreationsSince(any())).thenAnswer(
      (_) async => [
        (projectId: 'active', createdAt: DateTime.now()),
        (projectId: 'inactive', createdAt: DateTime.now()),
        (projectId: null, createdAt: DateTime.now()),
      ],
    );
    when(
      () => insights.getOpenCountsByProject(),
    ).thenAnswer((_) async => {'active': 1, 'inactive': 1});
    when(
      () => insights.getTrackingStart(),
    ).thenAnswer((_) async => trackingSince);
    when(
      () => insights.getPlannedTasksSince(any()),
    ).thenAnswer((_) async => []);
    when(
      () => insights.getOpenUndatedCreatedAt(),
    ).thenAnswer((_) async => [DateTime(2026)]);
  }

  test('has no on time stats before event tracking has started', () async {
    stubInsights();

    final result = await container.read(historyInsightsProvider.future);

    expect(result.velocity.map((v) => v.projectId), ['active']);
    expect(result.trackingSince, isNull);
    expect(result.onTime, isNull);
    expect(result.backlog.openCount, 1);
  });

  test('growth counts active projects and tasks without one', () async {
    stubInsights();

    final result = await container.read(historyInsightsProvider.future);

    expect(result.growth, hasLength(9));
    expect(result.growth.last.created, 2);
    expect(result.growth.last.finished, 1);
    expect(result.pace.recent, 1);
    expect(result.growth.first.start.isBefore(result.windowStart), isFalse);
  });

  test('a range change reloads the insights for the same window', () async {
    stubInsights(trackingSince: DateTime(2026, 1, 15));
    when(
      () => history.getCompletedInRange(
        any(),
        any(),
        limit: any(named: 'limit'),
        offset: any(named: 'offset'),
        filter: any(named: 'filter'),
      ),
    ).thenAnswer((_) async => []);
    when(
      () => history.getHistoryOverview(
        any(),
        any(),
        filter: any(named: 'filter'),
      ),
    ).thenAnswer((_) async => HistoryOverview.empty());

    final before = await container.read(historyInsightsProvider.future);
    when(() => insights.getOpenUndatedCreatedAt()).thenAnswer((_) async => []);
    final list = container.read(historyListProvider.notifier)
      ..setDateRange(
        DateTimeRange(start: DateTime(2026, 3, 4), end: DateTime(2026, 3, 8)),
      );
    await list.load();
    final after = await container.read(historyInsightsProvider.future);

    expect(before.onTime, isNotNull);
    expect(after.windowStart, before.windowStart);
    expect(before.backlog.openCount, 1);
    expect(after.backlog.openCount, 0);
    final sinces = verify(
      () => insights.getPlannedTasksSince(captureAny()),
    ).captured;
    expect(sinces, [before.windowStart, before.windowStart]);
  });
}
