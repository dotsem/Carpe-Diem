import 'dart:math' as math;

/// Widest a list's rows may grow before the surplus becomes side margin.
const double maxContentWidth = 840;

/// Horizontal inset per side that centers rows capped at [maxWidth] inside a
/// viewport that stays full width, so the margins still scroll and the
/// scrollbar sits at the window edge.
double contentSideInset(
  double viewportWidth, {
  double maxWidth = maxContentWidth,
}) => math.max(0, (viewportWidth - maxWidth) / 2);
