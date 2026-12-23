import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_app/providers.dart';

void main() {
  test('a provider follows its source, until it is disposed', () {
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
  });

  test('a provider that fails is not tried again', () async {
    var tries = 0;
    final provider = FutureProvider<int>((ref) {
      tries++;
      throw const FormatException();
    });
    final container = ProviderContainer.test(retry: noRetry);
    container.listen(provider, (_, _) {}, onError: (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(tries, 1);
  });
}

class _Source extends ValueNotifier<int> {
  _Source() : super(0);

  bool get isFollowed => hasListeners;
}
