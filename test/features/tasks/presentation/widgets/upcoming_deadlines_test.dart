import 'package:carpe_diem/core/theme/app_theme.dart';
import 'package:carpe_diem/features/common/presentation/widgets/hover_popover.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/clock_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_deadline_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/home/upcoming_deadlines.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UpcomingDeadlines', () {
    final today = DateTime(2026, 6, 10);

    Future<void> pump(
      WidgetTester tester,
      List<DateTime> deadlines, {
      bool showPopover = true,
    }) => tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(
            () => _FixedSettings(showPopover: showPopover),
          ),
          clockProvider.overrideWithValue(today),
          upcomingDeadlinesDateTimeProvider.overrideWith(
            (ref) async => deadlines,
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: Row(children: [UpcomingDeadlines()])),
        ),
      ),
    );

    Color countColor(WidgetTester tester) =>
        tester.widget<Text>(find.byType(Text)).style!.color!;

    testWidgets('renders nothing while loading', (tester) async {
      await pump(tester, [today]);

      expect(find.byType(Text), findsNothing);
    });

    testWidgets('renders nothing without deadlines', (tester) async {
      await pump(tester, []);
      await tester.pump();

      expect(find.byType(Text), findsNothing);
    });

    testWidgets('shows the count in the error colour when imminent', (
      tester,
    ) async {
      await pump(tester, [
        today.add(const Duration(days: 1)),
        DateTime(2026, 7),
      ]);
      await tester.pump();

      expect(find.text('2'), findsOneWidget);
      expect(countColor(tester), AppColors.error);
    });

    testWidgets('uses the warning colour when approaching', (tester) async {
      await pump(tester, [today.add(const Duration(days: 3))]);
      await tester.pump();

      expect(countColor(tester), AppColors.warning);
    });

    testWidgets('stays neutral when the nearest deadline is far away', (
      tester,
    ) async {
      await pump(tester, [today.add(const Duration(days: 6))]);
      await tester.pump();

      expect(countColor(tester), isNot(AppColors.error));
      expect(countColor(tester), isNot(AppColors.warning));
    });

    testWidgets('no hover popover when the setting is off', (tester) async {
      await pump(tester, [today], showPopover: false);
      await tester.pump();

      expect(find.byType(HoverPopover), findsNothing);
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('hover popover when the setting is on', (tester) async {
      await pump(tester, [today]);
      await tester.pump();

      expect(find.byType(HoverPopover), findsOneWidget);
    });
  });
}

class _FixedSettings extends SettingsNotifier {
  final bool showPopover;
  _FixedSettings({required this.showPopover});

  @override
  SettingsState build() =>
      SettingsState({'show_popover_upcoming_deadlines': '$showPopover'});
}
