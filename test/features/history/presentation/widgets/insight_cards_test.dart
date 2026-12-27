import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/history/data/models/history_insights.dart';
import 'package:carpe_diem/features/history/presentation/widgets/on_time_card.dart';
import 'package:carpe_diem/features/history/presentation/widgets/progress_card.dart';
import 'package:carpe_diem/features/history/presentation/widgets/project_pace_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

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
          pace: (recent: 0, usual: null),
          backlog: const BacklogStats(openCount: 0),
          growth: const [],
          windowStart: DateTime(2026, 10, 24),
          trackingSince: trackingSince,
          onTime: onTime,
        );
    const stats = OnTimeStats(
      plannedAhead: (onTime: 1, total: 2),
      sameDay: (onTime: 0, total: 0),
      latestProjects: [(projectId: 'p', daysLate: 1.25, late: 3, total: 6)],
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
      expect(find.text('3 of 6 late'), findsOneWidget);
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

  group('ProgressCard', () {
    List<WeekGrowth> weeks({int created = 0, int finished = 0}) => [
      for (var i = 0; i < 9; i++)
        (
          start: DateTime(2026, 9, 21 + i * 7),
          created: i == 0 ? created : 0,
          finished: i == 0 ? finished : 0,
        ),
    ];
    const stats = BacklogStats(openCount: 131, medianAgeDays: 65.3);

    ProgressCard card({
      required List<WeekGrowth> growth,
      BacklogStats backlog = stats,
      FinishedPace pace = (recent: 16, usual: 42),
    }) => ProgressCard(pace: pace, growth: growth, backlog: backlog);

    testWidgets('compares the last 7 days with a usual week', (tester) async {
      await pump(tester, card(growth: weeks(created: 5, finished: 2)));
      expect(
        find.text('16 finished in the last 7 days, usually about 42'),
        findsOneWidget,
      );
      expect(find.text('+3'), findsOneWidget);
    });

    testWidgets('leaves out the usual week while it is unknown', (
      tester,
    ) async {
      await pump(
        tester,
        card(growth: weeks(created: 5), pace: (recent: 2, usual: null)),
      );
      expect(find.text('2 finished in the last 7 days'), findsOneWidget);
    });

    testWidgets('shows age and open count', (tester) async {
      await pump(tester, card(growth: weeks()));
      expect(
        find.text('Open tasks without a date: 131, median age 65 days.'),
        findsOneWidget,
      );
    });

    testWidgets('says when no open task lacks a date', (tester) async {
      await pump(
        tester,
        card(growth: weeks(), backlog: const BacklogStats(openCount: 0)),
      );
      expect(find.text('No open tasks without a date.'), findsOneWidget);
    });

    for (final (created, finished, text) in [
      (5, 2, '3 more created than finished in 9 weeks'),
      (2, 5, '3 more finished than created in 9 weeks'),
      (4, 4, 'As many created as finished in 9 weeks'),
    ]) {
      testWidgets('says "$text"', (tester) async {
        await pump(
          tester,
          card(
            growth: weeks(created: created, finished: finished),
          ),
        );
        expect(find.text(text), findsOneWidget);
      });
    }

    testWidgets('gives the numbers per week as semantic labels', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester, card(growth: weeks(created: 5, finished: 2)));
      expect(
        find.bySemanticsLabel('Week of Sep 21: 5 created, 2 finished'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('This week: 0 created, 0 finished'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('explains an empty chart', (tester) async {
      await pump(tester, card(growth: weeks()));
      expect(
        find.text('No tasks created or finished in the last 9 weeks.'),
        findsOneWidget,
      );
    });
  });

  group('ProjectPaceCard', () {
    final now = DateTime.now();
    ProjectVelocity project(
      String id, {
      required double delta,
      double recent = 0,
      double usual = 3,
    }) => ProjectVelocity(
      projectId: id,
      usualPerWeek: usual,
      recentPerWeek: recent,
      delta: delta,
      isNew: false,
      lastCompletedAt: DateTime(now.year, now.month, now.day - 12),
    );

    testWidgets('separates slowing projects from idle ones', (tester) async {
      await pump(
        tester,
        ProjectPaceCard(
          velocity: [
            project('a', delta: 2, recent: 5),
            project('b', delta: -2, recent: 1),
            project('c', delta: -8),
          ],
        ),
      );
      expect(find.text('~2 ahead'), findsOneWidget);
      expect(find.text('~2 behind'), findsOneWidget);
      expect(find.text('12 days'), findsOneWidget);
      expect(find.textContaining('8 behind'), findsNothing);
    });

    testWidgets('shows three of a long group until expanded', (tester) async {
      await pump(
        tester,
        ProjectPaceCard(
          velocity: [
            for (var i = 1; i <= 5; i++)
              project('$i', delta: -2, usual: i.toDouble()),
          ],
        ),
      );
      expect(find.text('usually 5.0/wk'), findsOneWidget);
      expect(find.text('usually 2.0/wk'), findsNothing);

      await tester.tap(find.text('Show all 5'));
      await tester.pump();

      expect(find.text('usually 1.0/wk'), findsOneWidget);
      expect(find.text('Show less'), findsOneWidget);
    });

    testWidgets('pace colors are readable on a light card', (tester) async {
      await pump(
        tester,
        ProjectPaceCard(
          velocity: [
            project('a', delta: 2, recent: 5),
            project('b', delta: -2, recent: 1),
          ],
        ),
      );
      for (final text in ['~2 ahead', '~2 behind']) {
        final color = tester.widget<Text>(find.text(text)).style!.color!;
        final contrast = 1.05 / (color.computeLuminance() + 0.05);
        expect(contrast, greaterThan(4.5), reason: text);
      }
    });

    testWidgets('opens the project when a row is tapped', (tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: ProjectPaceCard(velocity: [project('a', delta: -2)]),
            ),
          ),
          GoRoute(
            path: '/projects/:id',
            builder: (_, state) => Text('opened ${state.pathParameters['id']}'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            projectRepositoryProvider.overrideWithValue(
              MockProjectRepository(),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      await tester.tap(find.text('12 days'));
      await tester.pumpAndSettle();

      expect(find.text('opened a'), findsOneWidget);
    });

    testWidgets('says when every project is at its usual pace', (tester) async {
      await pump(tester, const ProjectPaceCard(velocity: []));
      expect(
        find.text('No project is ahead of or behind its usual pace.'),
        findsOneWidget,
      );
    });
  });
}
