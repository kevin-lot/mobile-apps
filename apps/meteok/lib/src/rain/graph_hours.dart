/// The hours of a graph: see [GraphHours].
library;

/// A graph goes from [start], at its left, to [end], at its right.
class GraphHours {
  const GraphHours({
    required this.end,
    required this.start,
    required this.times,
  });

  final DateTime end;

  final DateTime start;

  /// The times written under the graph, in their order. The first one is
  /// [start], and the last one is [end].
  final List<DateTime> times;

  /// The place of [time] on the width of the graph: 0 at [start], 1 at [end].
  double placeOf(DateTime time) {
    final length = end.difference(start).inSeconds;
    return length == 0 ? 0 : time.difference(start).inSeconds / length;
  }
}
