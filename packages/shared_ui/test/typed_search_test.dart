import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_ui/typed_search.dart';

void main() {
  const pause = Duration(milliseconds: 300);
  const almost = Duration(milliseconds: 299);
  const rest = Duration(milliseconds: 1);

  late TypedSearch search;

  /// Each query that the screen hears of.
  late List<String?> heard;

  setUp(() {
    heard = [];
    search = TypedSearch(minLength: 3, pause: pause);
    search.addListener(() => heard.add(search.query));
  });

  test(
    'the search waits for a pause in the typing: one search for a word',
    () {
      fakeAsync((time) {
        for (final text in ['dar', 'dart', 'dart w']) {
          search.type(text);
          time.elapse(almost);
        }
        expect(heard, isEmpty);
        time.elapse(rest);
        expect(heard, ['dart w']);
      });
    },
  );

  test(
    'a text too short starts no search, also with spaces or "Search"',
    () {
      fakeAsync((time) {
        search.type(' da ');
        time.elapse(pause);
        search.submit('da');
        expect(heard, isEmpty);
        expect(search.query, isNull);
      });
    },
  );

  test(
    'a text that gets too short ends the search at once, and the one that waits',
    () {
      fakeAsync((time) {
        search.submit('dart');
        search.type('darts');
        search.type('da');
        expect(heard, ['dart', null]);
        time.elapse(pause);
        expect(heard, ['dart', null]);
      });
    },
  );

  test(
    '"Search" on the keyboard does not wait, and searches one time',
    () {
      fakeAsync((time) {
        search.type('dart');
        search.submit('dart');
        expect(heard, ['dart']);
        time.elapse(pause);
        expect(heard, ['dart']);
      });
    },
  );

  test(
    'the same text again: no new search',
    () {
      fakeAsync((time) {
        search.submit('dart');
        search.type('dart w');
        search.type('dart ');
        time.elapse(pause);
        expect(heard, ['dart']);
      });
    },
  );

  test(
    'the screen closes: the search that waits does not start',
    () {
      fakeAsync((time) {
        search.type('dart');
        search.dispose();
        time.elapse(pause);
        expect(heard, isEmpty);
        expect(time.pendingTimers, isEmpty);
      });
    },
  );
}
