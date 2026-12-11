import 'package:carpe_diem/core/utils/key_value_map_utils.dart';

/// A persisted setting: its key, fallback and how to decode and encode `T`.
///
/// Build one through the typed factories; they fix `T`, so `set` and `get`
/// are checked by the compiler.
class Setting<T> {
  /// Storage key. Persisted, so never change an existing one.
  final String key;

  /// Value used when the key is missing or cannot be decoded.
  final T fallback;

  final T Function(Map<String, String>) _read;

  Setting._(this.key, this.fallback, this._read);

  static Setting<bool> boolean(String key, bool fallback) =>
      Setting._(key, fallback, (m) => m.getBool(key, fallback));

  static Setting<int> integer(String key, int fallback) =>
      Setting._(key, fallback, (m) => m.getInt(key, fallback));

  static Setting<double> decimal(String key, double fallback) =>
      Setting._(key, fallback, (m) => m.getDouble(key, fallback));

  static Setting<String> text(String key, String fallback) =>
      Setting._(key, fallback, (m) => m.getString(key, fallback));

  /// A string setting with no default; `null` means unset.
  static Setting<String?> optionalText(String key) =>
      Setting._(key, null, (m) => m[key]);

  static Setting<E> enumerated<E extends Enum>(
    String key,
    List<E> values,
    E fallback,
  ) => Setting._(key, fallback, (m) => m.getEnum(key, values, fallback));

  T read(Map<String, String> map) => _read(map);

  /// The stored string for [value], or `null` when the key must be deleted.
  String? encode(T value) => switch (value) {
    null => null,
    final Enum e => e.name,
    final Object o => o.toString(),
  };
}
