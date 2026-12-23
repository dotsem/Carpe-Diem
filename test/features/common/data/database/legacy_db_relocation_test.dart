import 'dart:io';

import 'package:carpe_diem/features/common/data/database/legacy_db_relocation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  group('common', () {
    late Directory root;
    late String legacyPath;
    late String targetPath;

    setUp(() {
      root = Directory.systemTemp.createTempSync('db_relocation_');
      legacyPath = p.join(root.path, 'Documents', 'carpe_diem.db');
      targetPath = p.join(root.path, 'Support', 'app', 'carpe_diem.db');
      Directory(p.dirname(legacyPath)).createSync(recursive: true);
    });

    tearDown(() => root.deleteSync(recursive: true));

    test('moves the legacy db and its sidecars into a new folder', () async {
      File(legacyPath).writeAsStringSync('db');
      File('$legacyPath-wal').writeAsStringSync('wal');
      File('$legacyPath-shm').writeAsStringSync('shm');

      await relocateLegacyDatabase(from: legacyPath, to: targetPath);

      expect(File(targetPath).readAsStringSync(), 'db');
      expect(File('$targetPath-wal').readAsStringSync(), 'wal');
      expect(File('$targetPath-shm').readAsStringSync(), 'shm');
      expect(File(legacyPath).existsSync(), isFalse);
      expect(File('$legacyPath-wal').existsSync(), isFalse);
      expect(File('$legacyPath-shm').existsSync(), isFalse);
    });

    test('never overwrites a db already at the target', () async {
      File(legacyPath).writeAsStringSync('old');
      File(targetPath)
        ..createSync(recursive: true)
        ..writeAsStringSync('current');

      await relocateLegacyDatabase(from: legacyPath, to: targetPath);

      expect(File(targetPath).readAsStringSync(), 'current');
      expect(File(legacyPath).readAsStringSync(), 'old');
    });

    test('does nothing when there is no legacy db', () async {
      await relocateLegacyDatabase(from: legacyPath, to: targetPath);

      expect(File(targetPath).existsSync(), isFalse);
    });

    test('does nothing when both paths are the same', () async {
      File(legacyPath).writeAsStringSync('db');

      await relocateLegacyDatabase(from: legacyPath, to: legacyPath);

      expect(File(legacyPath).readAsStringSync(), 'db');
    });
  });
}
