import 'package:flutter/material.dart';

/// Shared animation durations so equal kinds of motion move at equal speed.
abstract final class AppDurations {
  /// Hover reveals and keep-focus-visible scrolling (150ms).
  static const Duration fast = Durations.short3;

  /// In-place state changes: colors, highlights, fades, drag gaps (200ms).
  static const Duration normal = Durations.short4;

  /// Size/position changes: expand/collapse, panel slides (250ms).
  static const Duration layout = Durations.medium1;

  /// Long-distance scrolls (400ms).
  static const Duration slow = Durations.medium4;
}

/// Shared easing so all motion shares one feel.
abstract final class AppCurves {
  /// Anything changing or moving while staying on screen.
  static const Curve standard = Easing.standard;

  /// Things entering the screen.
  static const Curve enter = Easing.emphasizedDecelerate;

  /// Things leaving the screen.
  static const Curve exit = Easing.emphasizedAccelerate;
}
