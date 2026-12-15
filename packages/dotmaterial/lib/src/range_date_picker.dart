import 'package:dotmaterial/src/day_grid.dart';
import 'package:dotmaterial/src/move_cursor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class RangeDatePicker extends StatefulWidget {
  final DateTime initialStart;
  final DateTime initialEnd;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTimeRange> onRangeSelected;

  /// Key to step map; arrows only when null.
  final Map<LogicalKeyboardKey, DayStep>? keys;
  final int firstDayOfWeek;

  const RangeDatePicker({
    required this.initialStart,
    required this.initialEnd,
    required this.firstDate,
    required this.lastDate,
    required this.onRangeSelected,
    super.key,
    this.keys,
    this.firstDayOfWeek = DateTime.monday,
  });

  @override
  State<RangeDatePicker> createState() => _RangeDatePickerState();
}

class _RangeDatePickerState extends State<RangeDatePicker> {
  late DateTime _cursor;
  DateTime? _startDate;
  DateTime? _endDate;
  DateTime? _hoveredDate;
  bool _isSelecting = false;

  @override
  void initState() {
    super.initState();
    _cursor = DateUtils.dateOnly(widget.initialEnd);
    _startDate = widget.initialStart;
    _endDate = widget.initialEnd;
  }

  void _activate(DateTime date) {
    if (!_isSelecting) {
      setState(() {
        _cursor = date;
        _startDate = date;
        _endDate = null;
        _isSelecting = true;
      });
      return;
    }
    final start = _startDate!;
    final range = date.isBefore(start)
        ? DateTimeRange(start: date, end: start)
        : DateTimeRange(start: start, end: date);
    setState(() {
      _cursor = date;
      _startDate = range.start;
      _endDate = range.end;
      _isSelecting = false;
    });
    widget.onRangeSelected(range);
  }

  @override
  Widget build(BuildContext context) {
    return DayGrid(
      firstDate: widget.firstDate,
      lastDate: widget.lastDate,
      cursor: _cursor,
      start: _startDate,
      end: _endDate,
      hovered: _isSelecting ? (_hoveredDate ?? _cursor) : null,
      keys: widget.keys,
      firstDayOfWeek: widget.firstDayOfWeek,
      onCursorChanged: (date) => setState(() {
        _cursor = date;
        _hoveredDate = null;
      }),
      onActivate: _activate,
      onHover: (date) => setState(() => _hoveredDate = date),
    );
  }
}
