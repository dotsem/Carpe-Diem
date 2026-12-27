import 'package:carpe_diem/features/history/data/models/history_insights.dart';
import 'package:carpe_diem/features/history/data/models/history_overview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('history models aggregate and expose their values', () {
    expect(HistoryOverview.empty().totalCompleted, 0);
    expect(
      ProjectHistorySummary(
        projectId: null,
        projectName: 'None',
        taskCount: 1,
        color: 0,
      ).taskCount,
      1,
    );

    expect(
      ProjectVelocity(
        projectId: 'p',
        usualPerWeek: 1,
        recentPerWeek: 2,
        delta: 1,
        isNew: false,
        lastCompletedAt: DateTime(2026),
      ).projectId,
      'p',
    );
    expect(
      CompletionGap(
        start: DateTime(2026),
        end: DateTime(2026, 1, 2),
        days: 1,
      ).days,
      1,
    );
    expect(
      ActivityData(
        dailyCounts: const {},
        start: DateTime(2026),
        end: DateTime(2026),
      ).dailyCounts,
      isEmpty,
    );
  });
}
