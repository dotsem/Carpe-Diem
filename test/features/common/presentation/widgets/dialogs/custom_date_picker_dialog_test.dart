import 'package:carpe_diem/features/common/presentation/widgets/dialogs/custom_date_picker_dialog.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestSettings extends SettingsNotifier {
  final Map<String, String> values;

  _TestSettings(this.values);

  @override
  SettingsState build() => SettingsState(values);
}

void main() {
  late List<DateTime?> results;

  Future<void> open(
    WidgetTester tester, {
    Map<String, String> settings = const {},
  }) async {
    results = [];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(() => _TestSettings(settings)),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                results.add(
                  await showDialog<DateTime>(
                    context: context,
                    builder: (_) => CustomDatePickerDialog(
                      initialDate: DateTime(2026, 1, 15, 9, 30),
                      firstDate: DateTime(2026),
                      lastDate: DateTime(2026, 12, 31),
                    ),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pump();
  }

  testWidgets('arrows move the selection and Enter confirms it once', (
    tester,
  ) async {
    await open(tester);
    await press(tester, LogicalKeyboardKey.arrowDown);
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(results, isEmpty);
    await press(tester, LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(results, [DateTime(2026, 1, 23)]);
  });

  testWidgets('h/j/k/l move like arrows', (tester) async {
    await open(tester);
    await press(tester, LogicalKeyboardKey.keyJ);
    await press(tester, LogicalKeyboardKey.keyL);
    await press(tester, LogicalKeyboardKey.keyK);
    await press(tester, LogicalKeyboardKey.keyH);
    await press(tester, LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(results, [DateTime(2026, 1, 15)]);
  });

  testWidgets('Ctrl+Enter confirms the moved selection once', (tester) async {
    await open(tester);
    await press(tester, LogicalKeyboardKey.arrowUp);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();

    expect(results, [DateTime(2026, 1, 8)]);
  });

  testWidgets('clicking a day confirms it', (tester) async {
    await open(tester);
    await tester.tap(find.text('20'));
    await tester.pumpAndSettle();

    expect(results, [DateTime(2026, 1, 20)]);
  });

  testWidgets('Escape cancels without a result', (tester) async {
    await open(tester);
    await press(tester, LogicalKeyboardKey.arrowDown);
    await press(tester, LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(results, [null]);
  });

  testWidgets('week starts on the first-day-of-week setting', (tester) async {
    await open(tester);
    // 1 January 2026 is a Thursday: the fourth Monday-first column.
    final monday = tester.getCenter(find.text('1')).dx;
    await tester.pumpWidget(const SizedBox());

    await open(tester, settings: {'first_day_of_week': '${DateTime.sunday}'});
    final sunday = tester.getCenter(find.text('1')).dx;

    expect(sunday, greaterThan(monday));
  });
}
