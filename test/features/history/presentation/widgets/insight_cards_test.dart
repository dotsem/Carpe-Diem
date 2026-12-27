import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/history/data/models/history_insights.dart';
import 'package:carpe_diem/features/history/presentation/widgets/backlog_card.dart';
import 'package:carpe_diem/features/history/presentation/widgets/on_time_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/mock_repositories.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget card) async {
    // why: phone width, where the paired stat cards are narrowest
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectRepositoryProvider.overrideWithValue(MockProjectRepository()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Padding(padding: const EdgeInsets.all(16), child: card),
          ),
        ),
      ),
    );
  }

  group('OnTimeCard', () {
    HistoryInsights insights({DateTime? trackingSince, OnTimeStats? onTime}) =>
        HistoryInsights(
          velocity: const [],
          backlog: const BacklogStats(openCount: 0),
          windowStart: DateTime(2026, 10, 24),
          trackingSince: trackingSince,
          onTime: onTime,
        );
    const stats = OnTimeStats(
      plannedAhead: (onTime: 1, total: 2),
      sameDay: (onTime: 0, total: 0),
      latestProjects: [(projectId: 'p', daysLate: 1.25)],
    );

    testWidgets('shows both scores since tracking started', (tester) async {
      await pump(
        tester,
        OnTimeCard(
          insights: insights(
            trackingSince: DateTime(2026, 11, 17),
            onTime: stats,
          ),
        ),
      );
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('–'), findsOneWidget);
      expect(find.text('Since Nov 17'), findsOneWidget);
      expect(find.text('1 of 2 on time'), findsOneWidget);
      expect(find.text('No tasks yet'), findsOneWidget);
      expect(find.text('Average days late'), findsOneWidget);
    });

    testWidgets('shows the full window once tracking covers it', (
      tester,
    ) async {
      await pump(
        tester,
        OnTimeCard(
          insights: insights(trackingSince: DateTime(2026, 9), onTime: stats),
        ),
      );
      expect(find.text('Last 9 weeks'), findsOneWidget);
    });

    testWidgets('explains that data is being collected', (tester) async {
      await pump(tester, OnTimeCard(insights: insights()));
      expect(find.textContaining('Collecting data.'), findsOneWidget);
    });
  });

  group('BacklogCard', () {
    testWidgets('shows waits, ages and the open count', (tester) async {
      await pump(
        tester,
        const BacklogCard(
          stats: BacklogStats(
            openCount: 131,
            medianWaitDays: 0.4,
            medianAgeDays: 65.3,
          ),
        ),
      );
      expect(find.text('<1d'), findsOneWidget);
      expect(find.text('65d'), findsOneWidget);
      expect(find.text('Median of 131 tasks without a date'), findsOneWidget);
    });

    testWidgets('shows a dash without data', (tester) async {
      await pump(tester, const BacklogCard(stats: BacklogStats(openCount: 0)));
      expect(find.text('–'), findsNWidgets(2));
    });
  });
}
