import 'dart:async';

import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_provider.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_state.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tags/presentation/providers/tag_provider.dart';
import 'package:carpe_diem/features/tags/presentation/utils/tag_parser.dart';
import 'package:carpe_diem/features/tags/presentation/widgets/dialogs/create_tags_prompt_dialog.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_placement.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/task_form_values.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract final class TaskFormSubmitHandler {
  static Future<bool> submit({
    required BuildContext context,
    required WidgetRef ref,
    required String rawTitle,
    required String? description,
    required TaskFormValues values,
    required Task? initialTask,
    bool keepOpen = false,
  }) async {
    final parsedTagNames = TagParser.parseTags(rawTitle);
    final existingTags = ref.read(tagProvider).tags;
    final existingNamesSet = existingTags
        .map((t) => t.name.toLowerCase())
        .toSet();
    final newTagNames = parsedTagNames
        .where((name) => !existingNamesSet.contains(name.toLowerCase()))
        .toList();

    final finalTagIds = List<String>.from(values.tagIds);
    final tagsToStrip = <String>[];

    if (newTagNames.isNotEmpty) {
      final result = await showDialog<CreateTagsPromptResult>(
        context: context,
        builder: (_) => CreateTagsPromptDialog(newTagNames: newTagNames),
      );

      if (result == null || result == CreateTagsPromptResult.cancel) {
        return false;
      }

      if (result == CreateTagsPromptResult.createAndSave) {
        for (final name in newTagNames) {
          final newTag = await ref.read(tagProvider.notifier).addTag(name);
          finalTagIds.add(newTag.id);
        }
      } else if (result == CreateTagsPromptResult.saveWithoutTags) {
        tagsToStrip.addAll(newTagNames);
      }
    }

    final settings = ref.read(settingsProvider);
    var titleToSave = settings.get(Settings.keepTagsInTitle)
        ? rawTitle
        : TagParser.stripTags(rawTitle);
    if (settings.get(Settings.keepTagsInTitle) && tagsToStrip.isNotEmpty) {
      titleToSave = TagParser.stripSpecificTags(titleToSave, tagsToStrip);
    }

    final trimmedDesc = (description?.trim().isEmpty ?? true)
        ? null
        : description!.trim();

    if (initialTask != null) {
      unawaited(
        ref
            .read(taskProvider.notifier)
            .updateTask(
              initialTask.copyWith(
                title: titleToSave,
                description: trimmedDesc ?? '',
                scheduledDate: values.scheduledDate,
                deadline: values.deadline,
                blockedById: values.blockedById,
                projectId: values.projectId,
                parentId: values.parentId,
                labelIds: values.labelIds,
                tagIds: finalTagIds,
                isUrgent: values.placement == TaskPlacement.urgent,
              ),
              placement:
                  (initialTask.isUrgent &&
                      values.placement == TaskPlacement.urgent)
                  ? null
                  : values.placement,
            ),
      );
    } else {
      unawaited(
        ref
            .read(taskProvider.notifier)
            .addTask(
              values
                  .copyWith(tagIds: finalTagIds)
                  .toDraft(titleToSave, trimmedDesc),
            ),
      );
    }

    if (keepOpen) return true;

    final parentId = values.parentId;
    if (parentId != null && initialTask == null) {
      final sidebarState = ref.read(rightSidebarProvider);
      if (sidebarState.history.isNotEmpty &&
          sidebarState.history.last == EditTaskPanel(parentId)) {
        ref.read(rightSidebarProvider.notifier).pop();
      } else {
        ref.read(rightSidebarProvider.notifier).open(EditTaskPanel(parentId));
      }
    } else {
      ref.read(rightSidebarProvider.notifier).close();
    }
    return true;
  }
}
