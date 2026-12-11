import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/settings/presentation/widgets/settings_input_tiles.dart';
import 'package:carpe_diem/features/settings/presentation/widgets/settings_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TasksSection extends ConsumerWidget {
  const TasksSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        SettingsSection(
          title: 'Tasks',
          children: [
            SettingsSliderTile(
              icon: Icons.timer_outlined,
              title: 'Completion Delay',
              subtitle: 'Seconds to wait before marking task as complete',
              value: settings.get(Settings.taskCompletionDelay).toDouble(),
              min: 0,
              max: 10,
              divisions: 10,
              labelBuilder: (v) => '${v.round()}s',
              onChanged: (value) => settingsNotifier.set(
                Settings.taskCompletionDelay,
                value.round(),
              ),
            ),
            SettingsSwitchTile(
              icon: Icons.subdirectory_arrow_right_outlined,
              title: 'Inherit Parent Deadline',
              subtitle: 'New subtasks inherit parent deadline',
              value: settings.get(Settings.inheritParentDeadline),
              onChanged: (v) =>
                  settingsNotifier.set(Settings.inheritParentDeadline, v),
            ),
            SettingsSwitchTile(
              icon: Icons.folder_shared_outlined,
              title: 'Inherit Project Deadline',
              subtitle: 'New tasks inherit project deadline',
              value: settings.get(Settings.inheritProjectDeadline),
              onChanged: (v) =>
                  settingsNotifier.set(Settings.inheritProjectDeadline, v),
            ),
            SettingsSwitchTile(
              icon: Icons.priority_high_outlined,
              title: 'Prioritize Deadlines',
              subtitle: 'Sort tasks by deadline first',
              value: settings.get(Settings.prioritizeDeadlines),
              onChanged: (v) =>
                  settingsNotifier.set(Settings.prioritizeDeadlines, v),
            ),
            SettingsSwitchTile(
              icon: Icons.event_busy_outlined,
              title: 'Prioritize Overdue',
              subtitle: 'Show overdue tasks at the top of lists in kanban view',
              value: settings.get(Settings.prioritizeOverdue),
              onChanged: (v) =>
                  settingsNotifier.set(Settings.prioritizeOverdue, v),
            ),
          ],
        ),
      ],
    );
  }
}
