import 'package:flutter_test/flutter_test.dart';

import '../../tool/test_changed.dart';

void main() {
  group('affectedTests', () {
    test(
      'selects a test that reaches the changed file through other files',
      () {
        final tests = affectedTests(
          changed: {'lib/a.dart'},
          sources: {
            'lib/a.dart': '',
            'lib/b.dart': "import 'package:carpe_diem/a.dart';",
            'lib/c.dart': '',
            'test/b_test.dart': "import 'package:carpe_diem/b.dart';",
            'test/c_test.dart': "import 'package:carpe_diem/c.dart';",
          },
        );

        expect(tests, {'test/b_test.dart'});
      },
    );

    test('selects a changed test itself', () {
      final tests = affectedTests(
        changed: {'test/a_test.dart'},
        sources: {'test/a_test.dart': '', 'test/b_test.dart': ''},
      );

      expect(tests, {'test/a_test.dart'});
    });

    test('follows relative imports, exports and parts', () {
      final tests = affectedTests(
        changed: {'lib/model/task.freezed.dart'},
        sources: {
          'lib/model/task.dart': "part 'task.freezed.dart';",
          'lib/model/task.freezed.dart': "part of 'task.dart';",
          'lib/models.dart': "export 'package:carpe_diem/model/task.dart';",
          'test/helpers/fakes.dart': "import 'package:carpe_diem/models.dart';",
          'test/x/y/task_test.dart': "import '../../helpers/fakes.dart';",
        },
      );

      expect(tests, {'test/x/y/task_test.dart'});
    });

    test('selects app tests that reach a changed dotmaterial file', () {
      final tests = affectedTests(
        changed: {'packages/dotmaterial/lib/src/tab.dart'},
        sources: {
          'packages/dotmaterial/lib/dotmaterial.dart': "export 'src/tab.dart';",
          'packages/dotmaterial/lib/src/tab.dart': '',
          'packages/dotmaterial/test/tab_test.dart':
              "import 'package:dotmaterial/dotmaterial.dart';",
          'test/a_test.dart': "import 'package:dotmaterial/dotmaterial.dart';",
        },
      );

      expect(tests, {'test/a_test.dart'});
    });

    test('selects importers of a deleted file but never a deleted test', () {
      final tests = affectedTests(
        changed: {'lib/gone.dart', 'test/gone_test.dart'},
        sources: {'test/a_test.dart': "import 'package:carpe_diem/gone.dart';"},
      );

      expect(tests, {'test/a_test.dart'});
    });

    test('terminates on import cycles', () {
      final tests = affectedTests(
        changed: {'lib/a.dart'},
        sources: {
          'lib/a.dart': "import 'package:carpe_diem/b.dart';",
          'lib/b.dart': "import 'package:carpe_diem/a.dart';",
          'test/b_test.dart': "import 'package:carpe_diem/b.dart';",
        },
      );

      expect(tests, {'test/b_test.dart'});
    });
  });

  group('needsFullRun', () {
    for (final path in [
      'pubspec.yaml',
      'pubspec.lock',
      'flake.lock',
      'dart_test.yaml',
      'assets/images/logo.png',
      'test/flutter_test_config.dart',
    ]) {
      test('is true for $path', () {
        expect(needsFullRun({'lib/a.dart', path}), isTrue);
      });
    }

    test('is false for source, docs and CI files', () {
      expect(
        needsFullRun({'lib/a.dart', 'README.md', '.github/workflows/ci.yml'}),
        isFalse,
      );
    });
  });
}
