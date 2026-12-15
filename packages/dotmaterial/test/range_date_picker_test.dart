import 'dart:ui';

import 'package:dotmaterial/dotmaterial.dart';
import 'package:dotmaterial/src/range_date_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget picker({required ValueChanged<DateTimeRange> onSelected}) =>
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: RangeDatePicker(
              initialStart: DateTime(2026, 1, 10),
              initialEnd: DateTime(2026, 1, 15),
              firstDate: DateTime(2026, 1, 5),
              lastDate: DateTime(2026, 2, 20),
              onRangeSelected: onSelected,
            ),
          ),
        ),
      );

  testWidgets('selects a range and normalizes reverse selection', (
    tester,
  ) async {
    DateTimeRange? selected;
    await tester.pumpWidget(picker(onSelected: (range) => selected = range));

    expect(find.text('January 2026'), findsOneWidget);
    await tester.tap(find.text('20'));
    await tester.pump();
    await tester.tap(find.text('8'));
    await tester.pump();

    expect(selected!.start, DateTime(2026, 1, 8));
    expect(selected!.end, DateTime(2026, 1, 20));
  });

  testWidgets('navigates within limits and disables out-of-range days', (
    tester,
  ) async {
    await tester.pumpWidget(picker(onSelected: (_) {}));
    final left = find.widgetWithIcon(IconButton, Icons.chevron_left);
    final right = find.widgetWithIcon(IconButton, Icons.chevron_right);
    expect(tester.widget<IconButton>(left).onPressed, isNull);

    await tester.tap(right);
    await tester.pump();
    expect(find.text('February 2026'), findsOneWidget);
    expect(tester.widget<IconButton>(right).onPressed, isNull);
    await tester.tap(left);
    await tester.pump();
    expect(find.text('January 2026'), findsOneWidget);

    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.tap(find.text('6'));
    await tester.pump();
    expect(find.text('January 2026'), findsOneWidget);
  });

  testWidgets('hover previews a selecting range', (tester) async {
    await tester.pumpWidget(picker(onSelected: (_) {}));
    await tester.tap(find.text('10'));
    await tester.pump();
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);
    await gesture.addPointer(location: Offset.zero);
    await gesture.moveTo(tester.getCenter(find.text('14')));
    await tester.pump();
    await gesture.moveTo(const Offset(399, 700));
    await tester.pump();
  });

  testWidgets('marks today when it is not a range endpoint', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: RangeDatePicker(
              initialStart: today.subtract(const Duration(days: 3)),
              initialEnd: today.subtract(const Duration(days: 2)),
              firstDate: DateTime(today.year, today.month),
              lastDate: DateTime(today.year, today.month + 1, 0),
              onRangeSelected: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('${today.day}'), findsOneWidget);
  });

  group('first day of week', () {
    Widget weekPicker({int? firstDayOfWeek}) => MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 350,
          child: firstDayOfWeek == null
              ? RangeDatePicker(
                  initialStart: DateTime(2026, 1, 10),
                  initialEnd: DateTime(2026, 1, 15),
                  firstDate: DateTime(2026),
                  lastDate: DateTime(2026, 12, 31),
                  onRangeSelected: (_) {},
                )
              : RangeDatePicker(
                  initialStart: DateTime(2026, 1, 10),
                  initialEnd: DateTime(2026, 1, 15),
                  firstDate: DateTime(2026),
                  lastDate: DateTime(2026, 12, 31),
                  firstDayOfWeek: firstDayOfWeek,
                  onRangeSelected: (_) {},
                ),
        ),
      ),
    );

    double column(WidgetTester tester, String day) =>
        tester.getCenter(find.text(day)).dx / (350 / 7);

    testWidgets('starts on Monday by default', (tester) async {
      await tester.pumpWidget(weekPicker());

      // 1 January 2026 is a Thursday: the fourth column.
      expect(column(tester, '1'), closeTo(3.5, 0.01));
      expect(tester.widgetList<Text>(find.text('M')).length, 1);
      expect(column(tester, 'M'), closeTo(0.5, 0.01));
    });

    testWidgets('starts on Sunday when asked', (tester) async {
      await tester.pumpWidget(weekPicker(firstDayOfWeek: DateTime.sunday));

      expect(column(tester, '1'), closeTo(4.5, 0.01));
      expect(column(tester, 'M'), closeTo(1.5, 0.01));
    });

    testWidgets('vertical moves stay in the same weekday column', (
      tester,
    ) async {
      await tester.pumpWidget(weekPicker(firstDayOfWeek: DateTime.sunday));
      final before = column(tester, '15');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(column(tester, '22'), closeTo(before, 0.01));
    });
  });

  group('keyboard', () {
    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pump();
    }

    testWidgets('arrows move the cursor and Enter picks start then end', (
      tester,
    ) async {
      DateTimeRange? selected;
      await tester.pumpWidget(picker(onSelected: (range) => selected = range));

      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);
      expect(selected, isNull);
      await press(tester, LogicalKeyboardKey.arrowRight);
      await press(tester, LogicalKeyboardKey.enter);

      expect(selected!.start, DateTime(2026, 1, 22));
      expect(selected!.end, DateTime(2026, 1, 23));
    });

    testWidgets('a reversed keyboard selection is normalized', (tester) async {
      DateTimeRange? selected;
      await tester.pumpWidget(picker(onSelected: (range) => selected = range));

      await press(tester, LogicalKeyboardKey.enter);
      await press(tester, LogicalKeyboardKey.arrowUp);
      await press(tester, LogicalKeyboardKey.enter);

      expect(selected!.start, DateTime(2026, 1, 8));
      expect(selected!.end, DateTime(2026, 1, 15));
    });

    testWidgets('page keys change month and the cursor stops at the limit', (
      tester,
    ) async {
      DateTimeRange? selected;
      await tester.pumpWidget(picker(onSelected: (range) => selected = range));

      await press(tester, LogicalKeyboardKey.pageDown);
      expect(find.text('February 2026'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);
      await press(tester, LogicalKeyboardKey.enter);

      expect(selected!.start, DateTime(2026, 2, 20));
      expect(selected!.end, DateTime(2026, 2, 20));
    });

    testWidgets('injected keys move like arrows', (tester) async {
      DateTimeRange? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              child: RangeDatePicker(
                initialStart: DateTime(2026, 1, 10),
                initialEnd: DateTime(2026, 1, 15),
                firstDate: DateTime(2026, 1, 5),
                lastDate: DateTime(2026, 2, 20),
                keys: {
                  ...defaultDayGridKeys,
                  LogicalKeyboardKey.keyJ: (dx: 0, dy: 1),
                },
                onRangeSelected: (range) => selected = range,
              ),
            ),
          ),
        ),
      );

      await press(tester, LogicalKeyboardKey.keyJ);
      await press(tester, LogicalKeyboardKey.enter);
      await press(tester, LogicalKeyboardKey.enter);

      expect(selected!.start, DateTime(2026, 1, 22));
    });

    testWidgets('day cells expose date and selected semantics', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(picker(onSelected: (_) {}));

      final selected = tester.getSemantics(
        find.bySemanticsLabel('Thursday, January 15, 2026'),
      );
      final other = tester.getSemantics(
        find.bySemanticsLabel('Friday, January 16, 2026'),
      );
      expect(selected.flagsCollection.isSelected, Tristate.isTrue);
      expect(other.flagsCollection.isSelected, isNot(Tristate.isTrue));
      handle.dispose();
    });
  });

  group('dialog', () {
    late List<DateTimeRange?> results;

    Future<void> open(WidgetTester tester) async {
      results = [];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                results.add(
                  await showDialog<DateTimeRange>(
                    context: context,
                    builder: (_) => PickDateRangeDialog(
                      initialDateRange: DateTimeRange(
                        start: DateTime(2026, 1, 10),
                        end: DateTime(2026, 1, 15),
                      ),
                      firstDate: DateTime(2026),
                      lastDate: DateTime(2027),
                    ),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('10/1/2026'), findsOneWidget);
    }

    testWidgets('the second click confirms the range', (tester) async {
      await open(tester);
      await tester.tap(find.text('12'));
      await tester.tap(find.text('18'));
      await tester.pumpAndSettle();

      expect(results, [
        DateTimeRange(start: DateTime(2026, 1, 12), end: DateTime(2026, 1, 18)),
      ]);
    });

    testWidgets('Enter confirms the range once', (tester) async {
      await open(tester);
      for (final key in [
        LogicalKeyboardKey.enter,
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.enter,
      ]) {
        await tester.sendKeyEvent(key);
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(results, [
        DateTimeRange(start: DateTime(2026, 1, 15), end: DateTime(2026, 1, 16)),
      ]);
    });

    testWidgets('Ctrl+Enter confirms the initial range once', (tester) async {
      await open(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();

      expect(results, [
        DateTimeRange(start: DateTime(2026, 1, 10), end: DateTime(2026, 1, 15)),
      ]);
    });
  });
}
