import 'package:carpe_diem/features/common/presentation/widgets/hover_popover.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HoverPopover', () {
    const trigger = Key('trigger');
    const body = Key('body');

    Future<TestGesture> pumpAndHover(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Align(
            alignment: Alignment.topCenter,
            child: HoverPopover(
              popover: (_, _) =>
                  const SizedBox(key: body, width: 300, height: 200),
              child: const SizedBox(key: trigger, width: 50, height: 50),
            ),
          ),
        ),
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.byKey(trigger)));
      await tester.pump();
      return mouse;
    }

    testWidgets('opens below the trigger on hover', (tester) async {
      await pumpAndHover(tester);

      expect(find.byKey(body), findsOneWidget);
      expect(
        tester.getRect(find.byKey(body)).topCenter,
        tester.getRect(find.byKey(trigger)).bottomCenter + const Offset(0, 8),
      );
    });

    testWidgets('survives a diagonal move into the popover', (tester) async {
      final mouse = await pumpAndHover(tester);
      final popover = tester.getRect(find.byKey(body));
      final target = popover.bottomLeft + const Offset(20, -20);
      final start = tester.getBottomLeft(find.byKey(trigger));

      for (var t = 0.1; t <= 1.0; t += 0.1) {
        await mouse.moveTo(Offset.lerp(start, target, t)!);
        await tester.pump();
        expect(find.byKey(body), findsOneWidget);
      }
    });

    testWidgets('closes when the pointer moves away', (tester) async {
      final mouse = await pumpAndHover(tester);
      final right = tester.getTopRight(find.byKey(trigger));

      await mouse.moveTo(right + const Offset(40, -10));
      await tester.pump();

      expect(find.byKey(body), findsNothing);
    });

    testWidgets('a tooltip inside the popover can show', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Align(
            alignment: Alignment.topCenter,
            child: HoverPopover(
              popover: (_, _) => const Tooltip(
                message: 'inner tip',
                child: SizedBox(key: body, width: 300, height: 200),
              ),
              child: const SizedBox(key: trigger, width: 50, height: 50),
            ),
          ),
        ),
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.byKey(trigger)));
      await tester.pump();
      await mouse.moveTo(tester.getCenter(find.byKey(body)));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('inner tip'), findsOneWidget);
    });

    testWidgets('the popover can close itself', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Align(
            alignment: Alignment.topCenter,
            child: HoverPopover(
              popover: (_, close) => SizedBox(
                key: body,
                width: 300,
                height: 200,
                child: GestureDetector(onTap: close),
              ),
              child: const SizedBox(key: trigger, width: 50, height: 50),
            ),
          ),
        ),
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.byKey(trigger)));
      await tester.pump();
      await mouse.moveTo(tester.getCenter(find.byKey(body)));
      await tester.pump();

      await tester.tap(find.byKey(body), kind: PointerDeviceKind.mouse);
      await tester.pump();

      expect(find.byKey(body), findsNothing);
    });
  });
}
