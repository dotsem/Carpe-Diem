import 'dart:async';

import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/history/data/models/history_overview.dart';
import 'package:carpe_diem/features/history/presentation/screens/history_screen.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_repositories.dart';

void main() {
  group('HistoryScreen', () {
    setUpAll(() => registerFallbackValue(DateTime(2026)));

    testWidgets('loads history on open without modifying providers in build', (
      tester,
    ) async {
      final history = MockHistoryRepository();
      when(
        () => history.getCompletedInRange(
          any(),
          any(),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          filter: any(named: 'filter'),
        ),
      ).thenAnswer((_) => Completer<List<Task>>().future);
      when(
        () => history.getHistoryOverview(
          any(),
          any(),
          filter: any(named: 'filter'),
        ),
      ).thenAnswer((_) => Completer<HistoryOverview>().future);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            historyRepositoryProvider.overrideWithValue(history),
            projectRepositoryProvider.overrideWithValue(
              MockProjectRepository(),
            ),
            labelRepositoryProvider.overrideWithValue(MockLabelRepository()),
            tagRepositoryProvider.overrideWithValue(MockTagRepository()),
            filterModeRepositoryProvider.overrideWithValue(
              MockFilterModeRepository(),
            ),
            tagIconRepositoryProvider.overrideWithValue(
              MockTagIconRepository(),
            ),
            keyValueRepositoryProvider.overrideWithValue(
              MockKeyValueRepository(),
            ),
          ],
          child: const MaterialApp(home: HistoryScreen()),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });
}
