import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/ui/layer_state.dart';

void main() {
  test(
    'one step is ready: the map is ready',
    () {
      expect(
        LayerState.ofSteps([.failed, .loads, .ready]),
        LayerState.ready,
      );
    },
  );

  test(
    'a step still loads: the map waits',
    () {
      expect(
        LayerState.ofSteps([.failed, .loads]),
        LayerState.loads,
      );
    },
  );

  test(
    'each step failed: the map failed',
    () {
      expect(
        LayerState.ofSteps([.failed, .failed]),
        LayerState.failed,
      );
    },
  );
}
