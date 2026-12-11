import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/constants/settings_constants.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/settings/presentation/widgets/interactive_task_card.dart';
import 'package:carpe_diem/features/settings/presentation/widgets/settings_input_tiles.dart';
import 'package:carpe_diem/features/settings/presentation/widgets/settings_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppearanceSection extends ConsumerWidget {
  const AppearanceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        SettingsSection(
          title: 'Appearance',
          children: [
            SettingsDropdownTile<ThemeMode>(
              icon: Icons.palette_outlined,
              title: 'Theme Mode',
              subtitle: 'Choose your preferred theme',
              value: settings.get(Settings.themeMode),
              items: const [
                DropdownMenuItem(
                  value: ThemeMode.system,
                  child: Text('System'),
                ),
                DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
                DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
              ],
              onChanged: (value) {
                if (value != null) {
                  settingsNotifier.set(Settings.themeMode, value);
                }
              },
            ),
            SettingsDropdownTile<RightPanelPresentation>(
              icon: Icons.view_sidebar_outlined,
              title: 'Right Panel Layout',
              subtitle:
                  'Choose between an overlay drawer or docked split view on desktop',
              value: settings.get(Settings.rightPanelPresentation),
              items: const [
                DropdownMenuItem(
                  value: RightPanelPresentation.overlay,
                  child: Text('Overlay Drawer'),
                ),
                DropdownMenuItem(
                  value: RightPanelPresentation.docked,
                  child: Text('Docked Split View'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  settingsNotifier.set(Settings.rightPanelPresentation, value);
                }
              },
            ),
            SettingsSwitchTile(
              icon: Icons.compress_outlined,
              title: 'Compact Mode',
              subtitle: 'Reduce card size and text density',
              value: settings.get(Settings.compactMode),
              onChanged: (v) => settingsNotifier.set(Settings.compactMode, v),
            ),
            SettingsSwitchTile(
              icon: Icons.description_outlined,
              title: 'Show Descriptions',
              subtitle: 'Display task descriptions on cards',
              value: settings.get(Settings.showDescriptionOnCard),
              onChanged: (v) =>
                  settingsNotifier.set(Settings.showDescriptionOnCard, v),
            ),
            SettingsSwitchTile(
              icon: Icons.animation,
              title: 'Animations',
              subtitle: 'Enable or disable animations',
              value: settings.get(Settings.animationsEnabled),
              onChanged: (v) =>
                  settingsNotifier.set(Settings.animationsEnabled, v),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Task Card Gradient Width',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Drag on the card below to adjust project color intensity',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  InteractiveTaskCard(
                    initialWidth: settings.get(Settings.taskGradientWidth),
                    onChanged: (v) =>
                        settingsNotifier.set(Settings.taskGradientWidth, v),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
