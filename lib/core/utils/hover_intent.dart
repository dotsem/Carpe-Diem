import 'dart:ui';

/// Whether a pointer that moved from [from] to [to] is still heading into
/// [target]: [to] lies in [target] or in the "safe triangle" spanned by
/// [from] and the edge of [target] that faces it.
///
/// Lets a hover popover survive a diagonal move from its trigger.
bool isHeadingToward(Offset from, Offset to, Rect target) {
  if (target.contains(to)) return true;
  final (a, b) = switch (from) {
    _ when from.dy <= target.top => (target.topLeft, target.topRight),
    _ when from.dy >= target.bottom => (target.bottomLeft, target.bottomRight),
    _ when from.dx <= target.left => (target.topLeft, target.bottomLeft),
    _ => (target.topRight, target.bottomRight),
  };
  return _triangleContains(from, a, b, to);
}

bool _triangleContains(Offset a, Offset b, Offset c, Offset p) {
  double side(Offset u, Offset v) =>
      (v.dx - u.dx) * (p.dy - u.dy) - (v.dy - u.dy) * (p.dx - u.dx);
  final d1 = side(a, b);
  final d2 = side(b, c);
  final d3 = side(c, a);
  final hasNegative = d1 < 0 || d2 < 0 || d3 < 0;
  final hasPositive = d1 > 0 || d2 > 0 || d3 > 0;
  return !(hasNegative && hasPositive);
}
