String requiredModelValue(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'must not be empty');
  }
  return value;
}

String readModelString(Map<Object?, Object?> dto, String key) {
  final value = dto[key];
  if (value is! String) {
    throw FormatException('Expected a string for "$key".');
  }
  return value;
}

int readModelInt(Map<Object?, Object?> dto, String key) {
  final value = dto[key];
  if (value is! int) {
    throw FormatException('Expected an integer for "$key".');
  }
  return value;
}

Map<Object?, Object?> readModelMap(Object? value, String field) {
  if (value is! Map) {
    throw FormatException('Expected a map for "$field".');
  }
  return Map<Object?, Object?>.from(value);
}

List<Object?> readModelList(Map<Object?, Object?> dto, String key) {
  final value = dto[key];
  if (value is! List) {
    throw FormatException('Expected a list for "$key".');
  }
  return List<Object?>.from(value);
}

T modelEnumByName<T extends Enum>(List<T> values, String name, String field) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  throw FormatException('Unknown $field "$name".');
}

bool modelListsEqual<T>(List<T> left, List<T> right) {
  if (identical(left, right)) return true;
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}

bool modelMapsEqual<K, V>(Map<K, V> left, Map<K, V> right) {
  if (identical(left, right)) return true;
  if (left.length != right.length) return false;
  for (final entry in left.entries) {
    if (entry.value != right[entry.key]) return false;
  }
  return true;
}
