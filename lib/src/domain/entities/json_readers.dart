/// Lenient readers used by the `fromJson` factories.
///
/// Remote configs are often hand-written: a numeric `app_store_id`, a
/// quoted build number or a `"true"` string must not turn the whole check
/// into a parse error. Each reader converts what it safely can and returns
/// `null` for anything else, so the caller can fall back to its default.
library;

/// Reads a string, converting numbers (e.g. `1234567890`) to text.
String? readString(Object? value) => switch (value) {
  final String s => s,
  final num n => n.toString(),
  _ => null,
};

/// Reads an integer from an `int`, an integral `double` or a numeric
/// string.
int? readInt(Object? value) => switch (value) {
  final int i => i,
  final double d when d.isFinite && d == d.truncateToDouble() => d.toInt(),
  final String s => int.tryParse(s.trim()),
  _ => null,
};

/// Reads a boolean from a `bool`, `"true"`/`"false"`, `"1"`/`"0"` or a
/// number (non-zero is `true`).
bool? readBool(Object? value) => switch (value) {
  final bool b => b,
  final num n => n != 0,
  final String s => switch (s.trim().toLowerCase()) {
    'true' || '1' => true,
    'false' || '0' => false,
    _ => null,
  },
  _ => null,
};

/// Reads a JSON object, dropping any non-string keys.
Map<String, dynamic>? readMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is! Map) return null;
  return <String, dynamic>{
    for (final MapEntry(:key, :value) in value.entries)
      if (key is String) key: value,
  };
}
