import 'package:dotmaterial/dialogs/sized_dialog.dart';
import 'package:dotmaterial/src/move_cursor.dart';
import 'package:dotmaterial/src/range_date_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PickDateRangeDialog extends StatefulWidget {
  final DateTimeRange initialDateRange;
  final DateTime firstDate;
  final DateTime lastDate;
  final Map<LogicalKeyboardKey, DayStep>? keys;
  final int firstDayOfWeek;

  const PickDateRangeDialog({
    required this.initialDateRange,
    required this.firstDate,
    required this.lastDate,
    super.key,
    this.keys,
    this.firstDayOfWeek = DateTime.monday,
  });

  @override
  State<PickDateRangeDialog> createState() => _PickDateRangeDialogState();
}

class _PickDateRangeDialogState extends State<PickDateRangeDialog> {
  DateTime get _startDate => widget.initialDateRange.start;
  DateTime get _endDate => widget.initialDateRange.end;

  void _submit() {
    Navigator.of(context).pop(DateTimeRange(start: _startDate, end: _endDate));
  }

  @override
  Widget build(BuildContext context) {
    return SizedDialog(
      onSubmit: _submit,
      padding: EdgeInsets.zero,
      child: SizedBox(
        width: 330,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: _DateTab(label: 'START', date: _startDate),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _DateTab(label: 'END', date: _endDate),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: RangeDatePicker(
                initialStart: _startDate,
                initialEnd: _endDate,
                firstDate: widget.firstDate,
                lastDate: widget.lastDate,
                keys: widget.keys,
                firstDayOfWeek: widget.firstDayOfWeek,
                onRangeSelected: (range) => Navigator.of(context).pop(range),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateTab extends StatelessWidget {
  final String label;
  final DateTime date;

  const _DateTab({required this.label, required this.date});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(
          color: Theme.of(context).colorScheme.primary,
          width: 2,
        ),
        borderRadius: BorderRadius.circular(8),
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${date.day}/${date.month}/${date.year}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
