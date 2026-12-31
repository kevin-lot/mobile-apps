/// The country of an Apple store: 2 lower-case letters.
extension type const CountryCode._(String value) implements Object {
  factory CountryCode(String value) {
    return tryParse(value) ?? (throw ArgumentError.value(value, 'value', 'must be 2 letters'));
  }

  static const france = CountryCode._('fr');

  static CountryCode? tryParse(String value) {
    return _twoLetters.hasMatch(value) ? CountryCode._(value) : null;
  }
}

final _twoLetters = RegExp(r'^[a-z]{2}$');
