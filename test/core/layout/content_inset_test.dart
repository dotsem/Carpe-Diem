import 'package:carpe_diem/core/layout/content_inset.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('contentSideInset', () {
    test('splits the surplus over both sides on wide viewports', () {
      expect(contentSideInset(1840), 500);
    });

    test('is zero at or below the cap', () {
      expect(contentSideInset(840), 0);
      expect(contentSideInset(500), 0);
    });
  });
}
