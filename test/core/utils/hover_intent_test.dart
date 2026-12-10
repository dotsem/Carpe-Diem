import 'package:carpe_diem/core/utils/hover_intent.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isHeadingToward', () {
    // popover below and to the left of the pointer, like the deadlines tile
    const popover = Rect.fromLTRB(0, 100, 300, 300);
    const from = Offset(280, 80);

    test('straight down into the near edge keeps the intent', () {
      expect(isHeadingToward(from, const Offset(280, 90), popover), isTrue);
    });

    test('diagonal towards the far corner keeps the intent', () {
      expect(isHeadingToward(from, const Offset(200, 90), popover), isTrue);
    });

    test('sideways away from the popover loses the intent', () {
      expect(isHeadingToward(from, const Offset(320, 80), popover), isFalse);
    });

    test('moving back up loses the intent', () {
      expect(isHeadingToward(from, const Offset(280, 70), popover), isFalse);
    });

    test('a pointer that did not move keeps the intent', () {
      expect(isHeadingToward(from, from, popover), isTrue);
    });

    test(
      'uses the edge facing the pointer when the popover is to the right',
      () {
        const right = Rect.fromLTRB(100, 0, 300, 200);
        const start = Offset(80, 100);
        expect(isHeadingToward(start, const Offset(90, 60), right), isTrue);
        expect(isHeadingToward(start, const Offset(70, 100), right), isFalse);
      },
    );

    test('a pointer inside the target is always heading toward it', () {
      expect(
        isHeadingToward(const Offset(10, 150), const Offset(20, 160), popover),
        isTrue,
      );
    });
  });
}
