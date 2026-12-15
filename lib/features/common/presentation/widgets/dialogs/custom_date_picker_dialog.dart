import 'package:carpe_diem/features/common/presentation/shortcuts/date_picker_keys.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:dotmaterial/dotmaterial.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CustomDatePickerDialog extends ConsumerStatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final String? title;

  const CustomDatePickerDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    super.key,
    this.title,
  });

  @override
  ConsumerState<CustomDatePickerDialog> createState() =>
      _CustomDatePickerDialogState();
}

class _CustomDatePickerDialogState
    extends ConsumerState<CustomDatePickerDialog> {
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateUtils.dateOnly(widget.initialDate);
  }

  void _confirm(DateTime date) => Navigator.of(context).pop(date);

  @override
  Widget build(BuildContext context) {
    return SizedDialog(
      title: widget.title,
      onSubmit: () => _confirm(_selectedDate),
      submitText: 'OK',
      padding: EdgeInsets.zero,
      child: SizedBox(
        width: 330,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: DayGrid(
            firstDate: widget.firstDate,
            lastDate: widget.lastDate,
            cursor: _selectedDate,
            start: _selectedDate,
            end: _selectedDate,
            keys: datePickerKeyMap,
            firstDayOfWeek: ref.watch(
              settingsProvider.select((s) => s.get(Settings.firstDayOfWeek)),
            ),
            onCursorChanged: (date) => setState(() => _selectedDate = date),
            onActivate: _confirm,
          ),
        ),
      ),
    );
  }
}
