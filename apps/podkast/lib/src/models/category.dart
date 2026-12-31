/// The categories of the podcasts in the library: see [PodcastCategory].
library;

import 'package:flutter/foundation.dart';

/// The identifier of a category in the database.
extension type const CategoryId(int value) implements Object {}

/// The name of a category: short, and never empty.
extension type const CategoryName._(String value) implements Object {
  factory CategoryName(String value) {
    return tryParse(value) ?? (throw ArgumentError.value(value, 'value', 'must not be empty'));
  }

  /// The field of the name stops there.
  static const maxLength = 30;

  static CategoryName? tryParse(String value) {
    final name = value.trim();
    return name.isEmpty ? null : CategoryName._(name);
  }
}

/// A group of podcasts in the library, that the user makes and names.
@immutable
class PodcastCategory {
  const PodcastCategory({
    required this.id,
    required this.name,
  });

  final CategoryId id;
  final CategoryName name;

  @override
  int get hashCode {
    return Object.hash(id, name);
  }

  @override
  bool operator ==(Object other) {
    return other is PodcastCategory && other.id == id && other.name == name;
  }
}
