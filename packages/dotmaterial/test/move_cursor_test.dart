import 'package:dotmaterial/dotmaterial.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final first = DateTime(2026, 1, 5);
  final last = DateTime(2027, 3, 20);

  DateTime? move(DateTime cursor, LogicalKeyboardKey key) =>
      moveCursor(cursor, key, first, last);

  test('arrows move one day horizontally and one week vertically', () {
    final c = DateTime(2026, 6, 15);
    expect(move(c, LogicalKeyboardKey.arrowRight), DateTime(2026, 6, 16));
    expect(move(c, LogicalKeyboardKey.arrowLeft), DateTime(2026, 6, 14));
    expect(move(c, LogicalKeyboardKey.arrowDown), DateTime(2026, 6, 22));
    expect(move(c, LogicalKeyboardKey.arrowUp), DateTime(2026, 6, 8));
  });

  test('rolls over month and year boundaries', () {
    expect(
      move(DateTime(2026, 1, 31), LogicalKeyboardKey.arrowRight),
      DateTime(2026, 2),
    );
    expect(
      move(DateTime(2026, 12, 28), LogicalKeyboardKey.arrowDown),
      DateTime(2027, 1, 4),
    );
    expect(
      move(DateTime(2026, 3), LogicalKeyboardKey.arrowLeft),
      DateTime(2026, 2, 28),
    );
  });

  test('handles the leap day', () {
    final cursor = moveCursor(
      DateTime(2028, 2, 28),
      LogicalKeyboardKey.arrowRight,
      DateTime(2026),
      DateTime(2030),
    );
    expect(cursor, DateTime(2028, 2, 29));
  });

  test('clamps to the first and last date', () {
    expect(move(first, LogicalKeyboardKey.arrowLeft), first);
    expect(move(DateTime(2026, 1, 8), LogicalKeyboardKey.arrowUp), first);
    expect(move(last, LogicalKeyboardKey.arrowRight), last);
    expect(move(DateTime(2027, 3, 15), LogicalKeyboardKey.arrowDown), last);
  });

  test('page keys move a month and clamp the day to the month length', () {
    expect(
      move(DateTime(2026, 1, 31), LogicalKeyboardKey.pageDown),
      DateTime(2026, 2, 28),
    );
    expect(
      move(DateTime(2026, 3, 31), LogicalKeyboardKey.pageUp),
      DateTime(2026, 2, 28),
    );
    expect(
      move(DateTime(2026, 12, 10), LogicalKeyboardKey.pageDown),
      DateTime(2027, 1, 10),
    );
  });

  test('home and end jump to the month edges', () {
    final c = DateTime(2026, 6, 15);
    expect(move(c, LogicalKeyboardKey.home), DateTime(2026, 6));
    expect(move(c, LogicalKeyboardKey.end), DateTime(2026, 6, 30));
  });

  test('returns null for unmapped keys', () {
    expect(move(DateTime(2026, 6, 15), LogicalKeyboardKey.keyA), isNull);
    expect(move(DateTime(2026, 6, 15), LogicalKeyboardKey.keyJ), isNull);
  });

  test('uses an injected key map', () {
    final keys = {
      ...defaultDayGridKeys,
      LogicalKeyboardKey.keyJ: (dx: 0, dy: 1),
    };
    expect(
      moveCursor(
        DateTime(2026, 6, 15),
        LogicalKeyboardKey.keyJ,
        first,
        last,
        keys: keys,
      ),
      DateTime(2026, 6, 22),
    );
  });
}
