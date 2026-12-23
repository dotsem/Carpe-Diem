import 'dart:io';

import 'package:carpe_diem/core/toast/toast_utils.dart';
import 'package:carpe_diem/features/common/data/database/database_helper.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/settings/presentation/widgets/settings_input_tiles.dart';
import 'package:carpe_diem/features/settings/presentation/widgets/settings_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class DataManagementSection extends ConsumerWidget {
  const DataManagementSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        SettingsSection(
          title: 'Data Management',
          children: [
            SettingsDropdownTile<String>(
              icon: Icons.analytics_outlined,
              title: 'Default Stats Period',
              subtitle: 'Initial timeframe for history and statistics',
              value: settings.get(Settings.defaultStatsPeriod),
              items: const [
                DropdownMenuItem(value: 'daily', child: Text('Daily')),
                DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
              ],
              onChanged: (value) {
                if (value != null) {
                  settingsNotifier.set(Settings.defaultStatsPeriod, value);
                }
              },
            ),
            SettingsDropdownTile<int>(
              icon: Icons.auto_delete_outlined,
              title: 'History Retention',
              subtitle: 'Automatically delete old completed tasks',
              value: settings.get(Settings.historyRetention),
              items: const [
                DropdownMenuItem(value: 0, child: Text('Keep Forever')),
                DropdownMenuItem(value: 30, child: Text('30 Days')),
                DropdownMenuItem(value: 90, child: Text('90 Days')),
                DropdownMenuItem(value: 365, child: Text('1 Year')),
              ],
              onChanged: (value) {
                if (value != null) {
                  settingsNotifier.set(Settings.historyRetention, value);
                }
              },
            ),
            SettingsSwitchTile(
              icon: Icons.filter_alt_outlined,
              title: 'Hide archived projects',
              subtitle:
                  'They can still be temporarily shown by clicking "Show archived projects" button',
              value: settings.get(Settings.showActiveProjectsOnly),
              onChanged: (v) =>
                  settingsNotifier.set(Settings.showActiveProjectsOnly, v),
            ),
            if (Platform.isMacOS || Platform.isLinux || Platform.isWindows)
              SettingsTile(
                icon: Icons.folder_open_outlined,
                title: 'Open database folder',
                subtitle: 'Show the database file in your file manager',
                trailing: const Icon(Icons.open_in_new),
                onTap: () => _openDatabaseFolder(context),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _openDatabaseFolder(BuildContext context) async {
    final dir = await DatabaseHelper.databaseDirectory();
    final opened = await launchUrl(Uri.directory(dir.path));
    if (!opened && context.mounted) {
      ToastUtils.showError(
        'Could not open the database folder',
        context: context,
        subtitle: dir.path,
      );
    }
  }
}
