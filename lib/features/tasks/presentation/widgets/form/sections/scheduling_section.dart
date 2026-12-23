import 'package:carpe_diem/features/common/presentation/shortcuts/shortcut_keys.dart';
import 'package:carpe_diem/features/common/presentation/widgets/date_picker_button.dart';
import 'package:carpe_diem/features/common/presentation/widgets/section_card.dart';
import 'package:flutter/material.dart';

class SchedulingSection extends StatelessWidget {
  final DateTime? scheduledDate;
  final ValueChanged<DateTime?> onScheduledChanged;
  final DateTime? deadline;
  final ValueChanged<DateTime?> onDeadlineChanged;
  final int maxPlanningDays;
  final DatePickerController? scheduleController;
  final DatePickerController? deadlineController;

  const SchedulingSection({
    required this.scheduledDate,
    required this.onScheduledChanged,
    required this.deadline,
    required this.onDeadlineChanged,
    required this.maxPlanningDays,
    super.key,
    this.scheduleController,
    this.deadlineController,
  });

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      margin: const EdgeInsets.symmetric(vertical: 8),
      items: [
        SectionItem(
          icon: Icons.calendar_today_outlined,
          title: 'Schedule',
          shortcut: '$modKey + ${ScheduleKeys.upper}',
          child: DatePickerButton(
            label: 'Scheduled',
            controller: scheduleController,
            date: scheduledDate,
            onChanged: onScheduledChanged,
            lastDate: DateTime.now().add(Duration(days: maxPlanningDays)),
          ),
          beside: SectionItem(
            icon: Icons.flag_outlined,
            title: 'Deadline',
            shortcut: '$modKey + ${DeadlineKeys.upper}',
            child: DatePickerButton(
              label: 'Deadline',
              icon: Icons.flag_outlined,
              controller: deadlineController,
              date: deadline,
              onChanged: onDeadlineChanged,
            ),
          ),
        ),
      ],
    );
  }
}
