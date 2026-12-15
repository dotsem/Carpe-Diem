import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A cursor step in grid cells: one `dx` is a day, one `dy` is a week.
typedef DayStep = ({int dx, int dy});

/// Arrow keys, the default key map of the day grid.
final Map<LogicalKeyboardKey, DayStep> defaultDayGridKeys = {
  LogicalKeyboardKey.arrowLeft: (dx: -1, dy: 0),
  LogicalKeyboardKey.arrowRight: (dx: 1, dy: 0),
  LogicalKeyboardKey.arrowUp: (dx: 0, dy: -1),
  LogicalKeyboardKey.arrowDown: (dx: 0, dy: 1),
};

/// Moves [cursor] for [key] and clamps the result to `[first, last]`.
///
/// [keys] maps keys to day/week steps (arrows when null); page keys move a month and home/end
/// jump to the month edges. Returns null when [key] is not a movement key.
DateTime? moveCursor(
  DateTime cursor,
  LogicalKeyboardKey key,
  DateTime first,
  DateTime last, {
  Map<LogicalKeyboardKey, DayStep>? keys,
}) {
  final step = (keys ?? defaultDayGridKeys)[key];
  final DateTime moved;
  if (step != null) {
    moved = DateTime(
      cursor.year,
      cursor.month,
      cursor.day + step.dx + step.dy * DateTime.daysPerWeek,
    );
  } else if (key == LogicalKeyboardKey.pageUp ||
      key == LogicalKeyboardKey.pageDown) {
    final month = DateTime(
      cursor.year,
      cursor.month + (key == LogicalKeyboardKey.pageDown ? 1 : -1),
    );
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    moved = DateTime(
      month.year,
      month.month,
      math.min(cursor.day, daysInMonth),
    );
  } else if (key == LogicalKeyboardKey.home) {
    moved = DateTime(cursor.year, cursor.month);
  } else if (key == LogicalKeyboardKey.end) {
    moved = DateTime(cursor.year, cursor.month + 1, 0);
  } else {
    return null;
  }
  final lower = DateUtils.dateOnly(first);
  final upper = DateUtils.dateOnly(last);
  return moved.isBefore(lower)
      ? lower
      : moved.isAfter(upper)
      ? upper
      : moved;
}
