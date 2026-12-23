import 'dart:io';

const _sidecarSuffixes = ['-wal', '-shm', '-journal'];

/// Moves the SQLite database at [from], with its WAL/SHM/journal files,
/// to [to]. Does nothing when [from] is missing or [to] already exists.
Future<void> relocateLegacyDatabase({
  required String from,
  required String to,
}) async {
  if (from == to) return;
  if (!File(from).existsSync() || File(to).existsSync()) return;

  await File(to).parent.create(recursive: true);

  // why: the main file moves last, so an interrupted run is retried on next
  // launch instead of leaving a db at the target without its wal.
  for (final suffix in _sidecarSuffixes) {
    final sidecar = File('$from$suffix');
    if (sidecar.existsSync()) await _move(sidecar, '$to$suffix');
  }
  await _move(File(from), to);
}

Future<void> _move(File file, String target) async {
  try {
    await file.rename(target);
  } on FileSystemException {
    // why: rename fails across filesystems (e.g. ~/Documents on another mount)
    await file.copy(target);
    await file.delete();
  }
}
