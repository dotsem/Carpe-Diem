import 'package:carpe_diem/features/common/data/database/migration_registrar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('registered migration versions are strictly increasing', () {
    final versions = allMigrations
        .map((migration) => migration.version)
        .toList();
    expect(versions, isNotEmpty);
    for (var index = 1; index < versions.length; index++) {
      expect(versions[index], greaterThan(versions[index - 1]));
    }
  });
}
