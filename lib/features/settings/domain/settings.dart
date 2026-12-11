import 'package:carpe_diem/features/filter/data/models/task_filter.dart'
    show FilterInteractionMethod;
import 'package:carpe_diem/features/settings/domain/setting.dart';
import 'package:carpe_diem/features/settings/presentation/constants/settings_constants.dart';
import 'package:flutter/material.dart' show ThemeMode;

/// Every persisted setting. Keys are stored data: never rename one.
abstract final class Settings {
  static final Setting<int> maxPlanningDays = Setting.integer(
    'max_planning_days',
    7,
  );
  static final Setting<int> firstDayOfWeek = Setting.integer(
    'first_day_of_week',
    DateTime.monday,
  );
  static final Setting<int> taskCompletionDelay = Setting.integer(
    'task_delay',
    5,
  );
  static final Setting<bool> inheritParentDeadline = Setting.boolean(
    'inherit_parent_deadline',
    true,
  );
  static final Setting<bool> prioritizeDeadlines = Setting.boolean(
    'prioritize_deadlines',
    true,
  );
  static final Setting<bool> prioritizeOverdue = Setting.boolean(
    'prioritize_overdue',
    false,
  );
  static final Setting<bool> inheritProjectDeadline = Setting.boolean(
    'inherit_project_deadline',
    false,
  );
  static final Setting<ThemeMode> themeMode = Setting.enumerated(
    'theme_mode',
    ThemeMode.values,
    ThemeMode.system,
  );
  static final Setting<double> taskGradientWidth = Setting.decimal(
    'task_gradient_width',
    0.5,
  );
  static final Setting<bool> compactMode = Setting.boolean(
    'compact_mode',
    false,
  );
  static final Setting<bool> showDescriptionOnCard = Setting.boolean(
    'show_description_on_card',
    true,
  );
  static final Setting<String?> defaultProjectId = Setting.optionalText(
    'default_project_id',
  );
  static final Setting<int> historyRetention = Setting.integer(
    'history_retention',
    0, // 0 = forever
  );
  static final Setting<String> defaultStatsPeriod = Setting.text(
    'default_stats_period',
    'weekly',
  );
  static final Setting<bool> showActiveProjectsOnly = Setting.boolean(
    'show_active_projects_only',
    false,
  );
  static final Setting<bool> enableRandomTask = Setting.boolean(
    'enable_random_task',
    false,
  );
  static final Setting<FilterInteractionMethod> filterInteractionMethod =
      Setting.enumerated(
        'filter_interaction_method',
        FilterInteractionMethod.values,
        FilterInteractionMethod.cycle,
      );
  static final Setting<bool> persistentFilter = Setting.boolean(
    'persistent_filter',
    false,
  );
  static final Setting<Absorption> tagAbsorption = Setting.enumerated(
    'tag_absorption',
    Absorption.values,
    Absorption.append,
  );
  static final Setting<bool> keepTagsInTitle = Setting.boolean(
    'keep_tags_in_title',
    true,
  );
  static final Setting<bool> showHashtagInTitle = Setting.boolean(
    'show_hashtag_in_title',
    false,
  );
  static final Setting<bool> reviewState = Setting.boolean(
    'show_review_state',
    false,
  );
  static final Setting<RightPanelPresentation> rightPanelPresentation =
      Setting.enumerated(
        'right_panel_presentation',
        RightPanelPresentation.values,
        RightPanelPresentation.overlay,
      );
  static final Setting<bool> animationsEnabled = Setting.boolean(
    'animations_enabled',
    true,
  );
  static final Setting<bool> showPopoverUpcomingDeadlines = Setting.boolean(
    'show_popover_upcoming_deadlines',
    true,
  );
}
