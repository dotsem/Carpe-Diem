import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/clock_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final selectedDateProvider = NotifierProvider<SelectedDateNotifier, DateTime>(
  SelectedDateNotifier.new,
);

class SelectedDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = ref.read(clockProvider);
    return DateTime(now.year, now.month, now.day);
  }

  void select(DateTime date) => state = date;
}

final daysRangeProvider = Provider<List<DateTime>>((ref) {
  final settings = ref.watch(settingsProvider);
  final now = ref.watch(clockProvider);
  final today = DateTime(now.year, now.month, now.day);
  return List.generate(
    settings.get(Settings.maxPlanningDays) + 1,
    (i) => DateTime(today.year, today.month, today.day + i),
  );
});
