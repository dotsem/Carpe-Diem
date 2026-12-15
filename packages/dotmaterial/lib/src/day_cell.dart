import 'package:flutter/material.dart';

/// One day of a `DayGrid`: a range-aware, keyboard-cursor-aware cell.
class DayCell extends StatelessWidget {
  final DateTime date;
  final bool isEnabled;
  final bool isStart;
  final bool isEnd;
  final bool isInRange;
  final bool isHovered;
  final bool isCursor;
  final VoidCallback onTap;
  final void Function(bool) onHover;

  const DayCell({
    required this.date,
    required this.isEnabled,
    required this.isStart,
    required this.isEnd,
    required this.isInRange,
    required this.isHovered,
    required this.isCursor,
    required this.onTap,
    required this.onHover,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isToday = DateUtils.isSameDay(date, DateTime.now());
    final isEdge = isStart || isEnd;

    final Color textColor;
    if (!isEnabled) {
      textColor = scheme.onSurfaceVariant.withValues(alpha: 0.3);
    } else if (isEdge) {
      textColor = Colors.white;
    } else if (isInRange || isToday) {
      textColor = scheme.primary;
    } else {
      textColor = scheme.onSurface;
    }

    return Semantics(
      label: MaterialLocalizations.of(context).formatFullDate(date),
      selected: isEdge,
      button: true,
      enabled: isEnabled,
      excludeSemantics: true,
      onTap: isEnabled ? onTap : null,
      child: MouseRegion(
        onEnter: (_) => onHover(true),
        onExit: (_) => onHover(false),
        cursor: isEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          onTap: isEnabled ? onTap : null,
          child: Container(
            decoration: BoxDecoration(
              color: _backgroundColor(scheme),
              borderRadius: _borderRadius(),
              border: _border(scheme, isToday),
            ),
            child: Center(
              child: Text(
                date.day.toString(),
                style: TextStyle(
                  color: textColor,
                  fontWeight: (isEdge || isToday)
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Border? _border(ColorScheme scheme, bool isToday) {
    if (isCursor) return Border.all(color: scheme.primary, width: 2);
    if (isToday && !isStart && !isEnd) {
      return Border.all(color: scheme.primary.withValues(alpha: 0.5));
    }
    return null;
  }

  Color? _backgroundColor(ColorScheme scheme) {
    if (isStart || isEnd) return scheme.primary;
    if (isInRange) return scheme.primary.withValues(alpha: 0.2);
    if (isHovered) return scheme.surfaceContainerHigh;
    return null;
  }

  BorderRadius? _borderRadius() {
    if (isCursor) return BorderRadius.circular(20);
    if (isStart && isEnd) return BorderRadius.circular(20);
    if (isStart) {
      return const BorderRadius.horizontal(left: Radius.circular(20));
    }
    if (isEnd) return const BorderRadius.horizontal(right: Radius.circular(20));
    if (isInRange) return null;
    return BorderRadius.circular(20);
  }
}
