import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_provider.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_state.dart';
import 'package:carpe_diem/features/common/presentation/widgets/screen_main_focus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ScreenMainFocus', () {
    late ProviderContainer container;
    late FocusNode main;

    setUp(() {
      container = ProviderContainer();
      main = FocusNode();
    });

    tearDown(() {
      container.dispose();
      main.dispose();
    });

    Future<void> pumpScreen(WidgetTester tester, {FocusNode? other}) =>
        tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => Column(
                    children: [
                      ScreenMainFocus(
                        focusNode: main,
                        debugLabel: 'main',
                        child: const SizedBox(height: 10),
                      ),
                      if (other != null)
                        Focus(
                          focusNode: other,
                          child: const SizedBox(height: 10),
                        ),
                      if (ref.watch(rightSidebarProvider).isOpen)
                        const FocusScope(child: TextField(autofocus: true)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

    testWidgets('takes focus back when the sidebar closes with nothing focused', (
      tester,
    ) async {
      await pumpScreen(tester);
      // why: a mouse click on a non-focusable widget clears the scope's history
      main.unfocus();
      await tester.pump();

      container.read(rightSidebarProvider.notifier).open(const AddTaskPanel());
      await tester.pump();
      expect(main.hasFocus, isFalse);

      container.read(rightSidebarProvider.notifier).close();
      await tester.pump();
      await tester.pump();
      expect(main.hasPrimaryFocus, isTrue);
    });

    testWidgets('leaves focus alone when something else holds it', (
      tester,
    ) async {
      final other = FocusNode();
      addTearDown(other.dispose);
      await pumpScreen(tester, other: other);
      container.read(rightSidebarProvider.notifier).open(const AddTaskPanel());
      await tester.pump();

      container.read(rightSidebarProvider.notifier).close();
      other.requestFocus();
      await tester.pump();
      await tester.pump();
      expect(main.hasPrimaryFocus, isFalse);
    });
  });
}
