/// If the data of a map are there: see [LayerState].
library;

/// What a layer tells to its map. The map then shows its loader, the layer, or
/// the problem.
enum LayerState {
  failed,
  loads,
  ready;

  /// The state of a map with one of [steps] on the screen: one is enough. It
  /// failed when each one failed.
  static LayerState ofSteps(Iterable<LayerState> steps) {
    if (steps.contains(ready)) return ready;
    return steps.contains(loads) ? loads : failed;
  }
}
