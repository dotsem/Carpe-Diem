import 'package:carpe_diem/features/common/presentation/shortcuts/app_shortcuts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('modKey', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('is ⌘ on macOS', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      expect(modKey, '⌘');
    });

    test('is Ctrl on Linux and Windows', () {
      for (final platform in [TargetPlatform.linux, TargetPlatform.windows]) {
        debugDefaultTargetPlatformOverride = platform;
        expect(modKey, 'Ctrl');
      }
    });

    test('shortcut entries pick up the current platform', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final keys = globalShortcutEntries.map((e) => e.key);
      expect(keys, contains('⌘ + K'));
      expect(keys.where((k) => k.contains('Ctrl')), isEmpty);
    });
  });
}
