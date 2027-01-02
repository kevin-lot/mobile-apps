/// The search that follows the typing: see [TypedSearch].
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

/// Chooses when the text of a field becomes a search: after a [pause] in the typing, with [minLength] letters at least.
/// It notifies when its [query] changes. The screen makes the request.
class TypedSearch extends ChangeNotifier {
  TypedSearch({
    required this.minLength,
    required this.pause,
  });

  /// A shorter text finds too much: no search.
  final int minLength;

  /// The wait after the last letter: one request for a word.
  final Duration pause;

  String? _query;

  Timer? _wait;

  /// The text to search. Null: the typed text is too short.
  String? get query {
    return _query;
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  /// The user presses "Search" on the keyboard: no pause.
  void submit(String text) {
    _wait?.cancel();
    _search(_queryOf(text));
  }

  /// The user types. A text that is too short ends the search at once.
  void type(String text) {
    _wait?.cancel();
    final query = _queryOf(text);
    if (query == null) {
      _search(null);
      return;
    }
    _wait = Timer(pause, () => _search(query));
  }

  /// Null when [text] is too short.
  String? _queryOf(String text) {
    final query = text.trim();
    return query.length < minLength ? null : query;
  }

  void _search(String? query) {
    if (query == _query) return;
    _query = query;
    notifyListeners();
  }
}
