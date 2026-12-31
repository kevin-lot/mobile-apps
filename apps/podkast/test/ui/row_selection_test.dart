import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/ui/row_selection.dart';

void main() {
  const listed = [1, 2, 3, 4, 5, 6];
  const none = RowSelection<int>();

  List<int> keys(RowSelection<int> selection) {
    return listed.where(selection.contains).toList();
  }

  test(
    'a row starts it, and the last one ends it',
    () {
      expect(none.isEmpty, isTrue);
      final one = none.toggled(2, listed: listed);
      expect(keys(one), [2]);
      final two = one.toggled(5, listed: listed);
      expect(two.count, 2);
      expect(keys(two), [2, 5]);
      final left = two.toggled(2, listed: listed);
      expect(keys(left), [5]);
      expect(
        left.toggled(5, listed: listed).isEmpty,
        isTrue,
      );
      // A selection does not change: each step gives a new one.
      expect(keys(one), [2]);
    },
  );

  test(
    'a row that left the list is not counted',
    () {
      final selection = none.toggled(2, listed: listed).toggled(5, listed: listed);
      expect(selection.among([1, 2, 3]).count, 1);
      expect(selection.among([1, 3]).isEmpty, isTrue);
      // The next row forgets it.
      final next = selection.toggled(3, listed: [1, 2, 3]);
      expect(keys(next), [2, 3]);
    },
  );

  test(
    'a range: from the row touched last, up or down, and it only adds',
    () {
      final down = none.toggled(3, listed: listed).extendedTo(5, listed: listed);
      expect(keys(down), [3, 4, 5]);
      expect(
        keys(down.extendedTo(2, listed: listed)),
        [2, 3, 4, 5],
      );
      // Touched last, also when the touch unselects it.
      final off = down.toggled(3, listed: listed);
      expect(
        keys(off.extendedTo(1, listed: listed)),
        [1, 2, 3, 4, 5],
      );
    },
  );

  test(
    'a range from a row that is not in the list: its end only',
    () {
      final selection = none.toggled(2, listed: listed);
      expect(
        keys(selection.extendedTo(5, listed: [1, 3, 4, 5, 6])),
        [5],
      );
      expect(
        keys(none.extendedTo(4, listed: listed)),
        [4],
      );
    },
  );
}
