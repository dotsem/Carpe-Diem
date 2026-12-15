import 'package:carpe_diem/core/constants/app_constants.dart';
import 'package:carpe_diem/features/common/presentation/widgets/dialogs/custom_date_picker_dialog.dart';
import 'package:flutter/material.dart';

/// Lets a parent open a [DatePickerButton]'s dialog, e.g. from a shortcut.
class DatePickerController {
  VoidCallback? _open;

  void open() => _open?.call();
}

class DatePickerButton extends StatefulWidget {
  final String label;
  final DateTime? date;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final ValueChanged<DateTime?> onChanged;
  final IconData? icon;
  final DatePickerController? controller;

  const DatePickerButton({
    required this.label,
    required this.date,
    required this.onChanged,
    super.key,
    this.firstDate,
    this.lastDate,
    this.icon = Icons.calendar_today,
    this.controller,
  });

  @override
  State<DatePickerButton> createState() => _DatePickerButtonState();
}

class _DatePickerButtonState extends State<DatePickerButton> {
  @override
  void initState() {
    super.initState();
    widget.controller?._open = _pick;
  }

  @override
  void didUpdateWidget(DatePickerButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._open = null;
      widget.controller?._open = _pick;
    }
  }

  @override
  void dispose() {
    widget.controller?._open = null;
    super.dispose();
  }

  Future<void> _pick() async {
    final firstDate = widget.firstDate ?? AppConstants.appFirstDate;
    final lastDate = widget.lastDate ?? AppConstants.appLastDate;
    var initialDate = widget.date ?? DateTime.now();

    if (initialDate.isBefore(firstDate)) {
      initialDate = firstDate;
    } else if (initialDate.isAfter(lastDate)) {
      initialDate = lastDate;
    }

    final picked = await showDialog<DateTime>(
      context: context,
      builder: (context) => CustomDatePickerDialog(
        initialDate: initialDate,
        firstDate: firstDate,
        lastDate: lastDate,
        title: widget.label,
      ),
    );
    if (picked != null) widget.onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final date = widget.date;

    return InkWell(
      onTap: _pick,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          prefixIcon: Icon(
            widget.icon,
            size: 16,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          suffixIcon: date != null
              ? IconButton(
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: () => widget.onChanged(null),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
        ),
        child: Text(
          date != null
              ? '${date.day}/${date.month}/${date.year}'
              : widget.label,
          style: TextStyle(
            color: date != null
                ? Theme.of(context).colorScheme.onSurface
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
