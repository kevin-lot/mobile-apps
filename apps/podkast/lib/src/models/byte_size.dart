/// The size of a file, or of the free space, in bytes.
extension type const ByteSize._(int value) implements Object {
  factory ByteSize(int value) {
    return tryParse(value) ?? (throw ArgumentError.value(value, 'value', 'must not be negative'));
  }

  static const zero = ByteSize._(0);

  static ByteSize? tryParse(int? value) {
    return value == null || value < 0 ? null : ByteSize._(value);
  }

  /// What stays of this size once [used] is taken: zero at least.
  ByteSize without(ByteSize used) {
    return this > used ? this - used : zero;
  }

  ByteSize operator +(ByteSize other) {
    return ByteSize(value + other.value);
  }

  ByteSize operator -(ByteSize other) {
    return ByteSize(value - other.value);
  }

  bool operator >(ByteSize other) {
    return value > other.value;
  }
}
