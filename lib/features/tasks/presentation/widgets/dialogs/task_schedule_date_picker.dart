import 'package:carpe_diem/core/constants/app_constants.dart';
import 'package:carpe_diem/features/common/presentation/widgets/dialogs/custom_date_picker_dialog.dart';
import 'package:flutter/material.dart';

/// Opens the date picker within the task scheduling range.
Future<DateTime?> showTaskScheduleDatePicker(
  BuildContext context, {
  required DateTime today,
  required DateTime initialDate,
  required int maxPlanningDays,
}) => showDialog<DateTime>(
  context: context,
  builder: (_) => CustomDatePickerDialog(
    title: 'Scheduled',
    initialDate: initialDate,
    firstDate: AppConstants.appFirstDate,
    lastDate: DateTime(today.year, today.month, today.day + maxPlanningDays),
  ),
);
