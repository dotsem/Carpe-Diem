import 'package:carpe_diem/core/utils/date_time_utils.dart';

/// A relative scheduling action offered for a task or selection.
enum TaskDateShortcut { today, tomorrow, nextDay, nextWeek }

/// Resolves shortcuts in display order. A null [referenceDate] means unplanned.
Map<TaskDateShortcut, DateTime> taskDateShortcuts({
  required DateTime today,
  DateTime? referenceDate,
}) {
  final tomorrow = DateTime(today.year, today.month, today.day + 1);
  if (referenceDate == null) {
    return {
      TaskDateShortcut.today: today.normalize,
      TaskDateShortcut.tomorrow: tomorrow,
    };
  }
  if (today.isSameDay(referenceDate)) {
    return {
      TaskDateShortcut.tomorrow: tomorrow,
      if (isEndOfWorkWeek(today))
        TaskDateShortcut.nextWeek: DateTime(
          today.year,
          today.month,
          today.day + DateTime.daysPerWeek - today.weekday + DateTime.monday,
        ),
    };
  }
  return {
    TaskDateShortcut.today: today.normalize,
    TaskDateShortcut.nextDay: DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day + 1,
    ),
  };
}
