import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_app/providers.dart';
import 'package:shared_result/result.dart';

class _NoData implements Failure {
  const _NoData();

  @override
  String get message {
    return 'No data';
  }
}

class _Source extends ValueNotifier<int> {
  _Source() : super(0);

  bool get isFollowed {
    return hasListeners;
  }
}

void main() {
  test(
    'a provider follows its source, until it is disposed',
    () {
      final source = _Source();
      final provider = Provider<int>((ref) {
        follow(ref, source);
        return source.value;
      });
      final container = ProviderContainer.test();
      expect(container.read(provider), 0);

      source.value = 1;
      expect(container.read(provider), 1);
      expect(source.isFollowed, isTrue);

      container.dispose();
      expect(source.isFollowed, isFalse);
    },
  );

  test(
    'valueOrThrow: a provider shows the failure of a result',
    () async {
      final answers = <Result<int, _NoData>>[const Ok(1), const Err(_NoData())];
      final provider = FutureProvider.family<int, int>((ref, call) async => valueOrThrow(answers[call]));
      final container = ProviderContainer.test(retry: noRetry);
      for (final call in [0, 1]) {
        container.listen(
          provider(call),
          (_, _) {},
          onError: (_, _) {},
        );
      }
      await pumpEventQueue();
      expect(container.read(provider(0)).value, 1);
      expect(
        container.read(provider(1)).error,
        const _NoData(),
      );
    },
  );

  test(
    'a provider that fails is not tried again',
    () async {
      var tries = 0;
      final provider = FutureProvider<int>((ref) {
        tries++;
        throw const FormatException();
      });
      final container = ProviderContainer.test(retry: noRetry);
      container.listen(provider, (_, _) {}, onError: (_, _) {});
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(tries, 1);
    },
  );
}
