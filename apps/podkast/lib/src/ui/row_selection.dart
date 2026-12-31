/// The rows that the user selects in a list: see [RowSelection].
library;

/// The selected rows, by their keys: [K] has its own equality. A long press
/// starts it. With no row left, the list is a plain list again.
class RowSelection<K> {
  const RowSelection() : this._(const {}, null);

  const RowSelection._(
    this._keys,
    this._last,
  );

  final Set<K> _keys;

  /// The row touched last: where a range starts.
  final K? _last;

  int get count {
    return _keys.length;
  }

  bool get isEmpty {
    return _keys.isEmpty;
  }

  /// Without the rows that left [listed], for example hidden as played: an
  /// action must not count them.
  RowSelection<K> among(Iterable<K> listed) {
    return ._(
      {..._keys.intersection(listed.toSet())},
      _last,
    );
  }

  bool contains(K key) {
    return _keys.contains(key);
  }

  /// With the rows of [listed] from the one touched last to [key], the two
  /// included. If the first one is not in [listed], with [key] only.
  RowSelection<K> extendedTo(
    K key, {
    required List<K> listed,
  }) {
    final to = listed.indexOf(key);
    final from = switch (_last) {
      final last? when listed.contains(last) => listed.indexOf(last),
      _ => to,
    };
    final (first, last) = from <= to ? (from, to) : (to, from);
    return ._(
      {
        ...among(listed)._keys,
        ...listed.sublist(first, last + 1),
      },
      key,
    );
  }

  /// With the row of [key], or without it if it is selected.
  RowSelection<K> toggled(
    K key, {
    required Iterable<K> listed,
  }) {
    final keys = among(listed)._keys;
    if (!keys.remove(key)) keys.add(key);
    return ._(keys, key);
  }
}
