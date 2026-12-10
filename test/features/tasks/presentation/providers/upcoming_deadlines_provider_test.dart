import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/clock_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/selected_date_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_deadline_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/task_test_helpers.dart';

void main() {
  group('upcomingDeadlinesDateTimeProvider', () {
    final today = DateTime(2026, 6, 10);

    test('counts open unscheduled deadlines inside the window', () async {
      final repos = TestTaskRepositories()..setupDefaultStubs();
      final container = ProviderContainer(
        overrides: [
          ...repos.providerOverrides,
          clockProvider.overrideWithValue(today),
        ],
      );
      addTearDown(container.dispose);
      final days = container.read(daysRangeProvider);
      final inside = days[1];
      final beyond = days.last.add(const Duration(days: 5));
      when(
        () => repos.mockTaskRepo.getAll(
          prioritizeDeadlines: any(named: 'prioritizeDeadlines'),
          prioritizeOverdue: any(named: 'prioritizeOverdue'),
        ),
      ).thenAnswer(
        (_) async => [
          createTestTask(id: 'in', deadline: inside),
          createTestTask(id: 'planned', deadline: inside, scheduledDate: today),
          createTestTask(id: 'far', deadline: beyond),
          createTestTask(id: 'none'),
        ],
      );

      final result = await container.read(
        upcomingDeadlinesDateTimeProvider.future,
      );

      expect(result, [inside.normalize]);
    });
  });
}
