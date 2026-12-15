import 'package:dotmaterial/keyboard.dart';
import 'package:dotmaterial/src/day_cell.dart';
import 'package:dotmaterial/src/move_cursor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A month calendar driven by a keyboard [cursor].
///
/// The parent owns the cursor and the selection. Keys in [keys] (plus page,
/// home and end) report a new cursor through [onCursorChanged]; Enter and
/// taps report through [onActivate]. Ctrl/Cmd+Enter is left to the dialog.
class DayGrid extends StatefulWidget {
  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime cursor;
  final DateTime? start;
  final DateTime? end;

  /// End of a range being previewed while [end] is not set yet.
  final DateTime? hovered;

  /// Key to step map; arrows only when null.
  final Map<LogicalKeyboardKey, DayStep>? keys;

  /// A [DateTime.weekday] value: the column the week starts on.
  final int firstDayOfWeek;
  final ValueChanged<DateTime> onCursorChanged;
  final ValueChanged<DateTime> onActivate;
  final ValueChanged<DateTime?>? onHover;

  const DayGrid({
    required this.firstDate,
    required this.lastDate,
    required this.cursor,
    required this.onCursorChanged,
    required this.onActivate,
    super.key,
    this.start,
    this.end,
    this.hovered,
    this.keys,
    this.firstDayOfWeek = DateTime.monday,
    this.onHover,
  });

  @override
  State<DayGrid> createState() => _DayGridState();
}

class _DayGridState extends State<DayGrid> {
  late DateTime _viewMonth;
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _viewMonth = _monthOf(widget.cursor);
  }

  @override
  void didUpdateWidget(DayGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cursor != oldWidget.cursor) _viewMonth = _monthOf(widget.cursor);
  }

  DateTime _monthOf(DateTime date) => DateTime(date.year, date.month);

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (event is! KeyDownEvent || isControlOrMetaPressed()) {
        return KeyEventResult.ignored;
      }
      widget.onActivate(widget.cursor);
      return KeyEventResult.handled;
    }
    final moved = moveCursor(
      widget.cursor,
      key,
      widget.firstDate,
      widget.lastDate,
      keys: widget.keys,
    );
    if (moved == null) return KeyEventResult.ignored;
    widget.onCursorChanged(moved);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      onFocusChange: (focused) => setState(() => _hasFocus = focused),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeFocus(child: _buildHeader()),
          const SizedBox(height: 16),
          _buildWeekdays(),
          _buildGrid(),
        ],
      ),
    );
  }

  void _shiftMonth(int delta) => setState(
    () => _viewMonth = DateTime(_viewMonth.year, _viewMonth.month + delta),
  );

  Widget _buildHeader() {
    final scheme = Theme.of(context).colorScheme;
    final title = MaterialLocalizations.of(context).formatMonthYear(_viewMonth);
    final canGoBack = _viewMonth.isAfter(_monthOf(widget.firstDate));
    final canGoForward = _viewMonth.isBefore(_monthOf(widget.lastDate));
    return Row(
      children: [
        IconButton(
          icon: Icon(Icons.chevron_left, color: scheme.onSurfaceVariant),
          onPressed: canGoBack ? () => _shiftMonth(-1) : null,
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: scheme.onSurface,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
        IconButton(
          icon: Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
          onPressed: canGoForward ? () => _shiftMonth(1) : null,
        ),
      ],
    );
  }

  Widget _buildWeekdays() {
    final style = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontSize: 12,
      fontWeight: FontWeight.bold,
    );
    const mondayFirst = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Row(
      children: [
        for (var i = 0; i < DateTime.daysPerWeek; i++)
          Expanded(
            child: Center(
              child: Text(
                mondayFirst[(widget.firstDayOfWeek - 1 + i) %
                    DateTime.daysPerWeek],
                style: style,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildGrid() {
    final offset =
        (DateTime(_viewMonth.year, _viewMonth.month).weekday -
            widget.firstDayOfWeek) %
        DateTime.daysPerWeek;
    final totalCells =
        offset + DateUtils.getDaysInMonth(_viewMonth.year, _viewMonth.month);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 4,
      ),
      itemCount: 6 * 7,
      itemBuilder: (context, index) {
        if (index < offset || index >= totalCells) {
          return const SizedBox.shrink();
        }
        return _buildCell(
          DateTime(_viewMonth.year, _viewMonth.month, index - offset + 1),
        );
      },
    );
  }

  Widget _buildCell(DateTime date) {
    final isEnabled =
        !date.isBefore(DateUtils.dateOnly(widget.firstDate)) &&
        !date.isAfter(DateUtils.dateOnly(widget.lastDate));
    return DayCell(
      date: date,
      isEnabled: isEnabled,
      isStart: DateUtils.isSameDay(date, widget.start),
      isEnd: DateUtils.isSameDay(date, widget.end),
      isInRange: _isInRange(date),
      isHovered: DateUtils.isSameDay(date, widget.hovered),
      isCursor: _hasFocus && DateUtils.isSameDay(date, widget.cursor),
      onTap: () => widget.onActivate(date),
      onHover: (hovering) => widget.onHover?.call(hovering ? date : null),
    );
  }

  bool _isInRange(DateTime date) {
    final start = widget.start;
    final other = widget.end ?? widget.hovered;
    if (start == null || other == null) return false;
    final from = other.isBefore(start) ? other : start;
    final to = other.isBefore(start) ? start : other;
    return !date.isBefore(DateUtils.dateOnly(from)) &&
        !date.isAfter(DateUtils.dateOnly(to));
  }
}
