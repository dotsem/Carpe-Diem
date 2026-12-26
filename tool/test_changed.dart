import 'dart:io';

const _dotmaterial = 'packages/dotmaterial';

const _packageRoots = {
  'package:carpe_diem/': 'lib/',
  'package:dotmaterial/': '$_dotmaterial/lib/',
};

// shortcut: ignores conditional imports, extend when the first one is added
final _directive = RegExp(
  r"^(?:import|export|part)\s+'([^']+)'",
  multiLine: true,
);

/// Runs the tests affected by the changes since the branch left `args[0]`,
/// including uncommitted and untracked files.
Future<void> main(List<String> args) async {
  final mergeBase = _git(['merge-base', 'HEAD', args.single]).single;
  final untracked = _git(['ls-files', '--others', '--exclude-standard']);
  final changed = {
    // why: without --no-renames the old path is hidden, and stale importers with it
    ..._git(['diff', '--name-only', '--no-renames', mergeBase]),
    ...untracked,
  };

  if (needsFullRun(changed)) {
    stdout.writeln('Config or assets changed, running all tests');
    await _flutterTest([]);
  } else {
    final tests = affectedTests(
      changed: changed,
      sources: {
        for (final path in _git(['ls-files']).followedBy(untracked))
          if (path.endsWith('.dart') && File(path).existsSync())
            path: File(path).readAsStringSync(),
      },
    );
    stdout.writeln('${tests.length} affected test files');
    if (tests.isNotEmpty) await _flutterTest(tests.toList()..sort());
  }

  if (changed.any((path) => path.startsWith('$_dotmaterial/'))) {
    stdout.writeln('dotmaterial changed, running its tests');
    await _flutterTest([], workingDirectory: _dotmaterial);
  }
}

/// The app test files that are in [changed] or import a changed file, directly
/// or through other files. [sources] maps each existing Dart file to its content.
Set<String> affectedTests({
  required Set<String> changed,
  required Map<String, String> sources,
}) {
  final importers = <String, Set<String>>{};
  for (final MapEntry(key: file, value: source) in sources.entries) {
    for (final match in _directive.allMatches(source)) {
      importers
          .putIfAbsent(_resolve(match[1]!, from: file), () => {})
          .add(file);
    }
  }

  final reached = {...changed};
  final pending = [...changed];
  while (pending.isNotEmpty) {
    pending.addAll(
      (importers[pending.removeLast()] ?? const {}).where(reached.add).toList(),
    );
  }

  return reached
      .where(
        (path) =>
            path.startsWith('test/') &&
            path.endsWith('_test.dart') &&
            sources.containsKey(path),
      )
      .toSet();
}

/// Whether [changed] has a file that can affect tests without being imported.
bool needsFullRun(Set<String> changed) => changed.any(
  (path) =>
      path.startsWith('assets/') ||
      const {
        'pubspec.yaml',
        'pubspec.lock',
        'flake.nix',
        'flake.lock',
        'dart_test.yaml',
      }.contains(path) ||
      path.endsWith('/flutter_test_config.dart'),
);

String _resolve(String uri, {required String from}) {
  for (final MapEntry(key: package, value: root) in _packageRoots.entries) {
    if (uri.startsWith(package)) return root + uri.substring(package.length);
  }
  return Uri.parse(from).resolve(uri).toString();
}

List<String> _git(List<String> args) {
  final result = Process.runSync('git', args);
  if (result.exitCode != 0) {
    stderr.write(result.stderr);
    exit(result.exitCode);
  }
  return (result.stdout as String).trim().split('\n')..remove('');
}

Future<void> _flutterTest(
  List<String> files, {
  String? workingDirectory,
}) async {
  final process = await Process.start(
    'flutter',
    ['test', ...files],
    workingDirectory: workingDirectory,
    mode: ProcessStartMode.inheritStdio,
  );
  final code = await process.exitCode;
  if (code != 0) exitCode = code;
}
