/// A closed value set whose members carry the spelling the server and storage use.
abstract interface class WireValue {
  String get wire;
}

/// The member of [values] spelled [wire], or null for a missing or unknown spelling.
T? fromWire<T extends WireValue>(List<T> values, String? wire) {
  for (final value in values) {
    if (value.wire == wire) return value;
  }
  return null;
}
