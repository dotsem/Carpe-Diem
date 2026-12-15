import 'package:carpe_diem/features/common/presentation/shortcuts/shortcut_keys.dart';
import 'package:dotmaterial/dotmaterial.dart';
import 'package:flutter/services.dart';

/// Arrows plus the app's vim-style traversal keys for the date pickers.
final Map<LogicalKeyboardKey, DayStep> datePickerKeyMap = {
  ...defaultDayGridKeys,
  LeftKeys.keyboardKey: (dx: -1, dy: 0),
  RightKeys.keyboardKey: (dx: 1, dy: 0),
  UpKeys.keyboardKey: (dx: 0, dy: -1),
  DownKeys.keyboardKey: (dx: 0, dy: 1),
};
