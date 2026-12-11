import 'package:carpe_diem/features/common/data/repositories/interfaces.dart';
import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/settings/domain/setting.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/tasks/domain/task_prefs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SettingsState {
  final Map<String, String> _map;

  const SettingsState(this._map);

  TaskPrefs get taskPrefs => (
    prioritizeDeadlines: get(Settings.prioritizeDeadlines),
    prioritizeOverdue: get(Settings.prioritizeOverdue),
    inheritParentDeadline: get(Settings.inheritParentDeadline),
  );

  T get<T>(Setting<T> setting) => setting.read(_map);
}

class SettingsNotifier extends Notifier<SettingsState> {
  late final IKeyValueRepository _repo;
  final Map<String, Future<void>> _writeQueues = {};

  @override
  SettingsState build() {
    _repo = ref.watch(keyValueRepositoryProvider);
    return const SettingsState({});
  }

  Future<void> loadSettings() async {
    try {
      final map = await _repo.getAll();
      state = SettingsState(map);
    } on Object catch (e) {
      debugPrint('Failed to load settings: $e');
      state = const SettingsState({});
    }
  }

  Future<void> set<T>(Setting<T> setting, T value) async {
    final key = setting.key;
    final encoded = setting.encode(value);
    final updatedMap = Map<String, String>.from(state._map);
    if (encoded == null) {
      updatedMap.remove(key);
    } else {
      updatedMap[key] = encoded;
    }
    state = SettingsState(updatedMap);

    final queue = _writeQueues[key] ?? Future.value();
    final writeTask = queue
        .catchError((_) {})
        .then(
          (_) => encoded == null ? _repo.delete(key) : _repo.set(key, encoded),
        );
    _writeQueues[key] = writeTask;
    await writeTask;
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(() {
  return SettingsNotifier();
});
