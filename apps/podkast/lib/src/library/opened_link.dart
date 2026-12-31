import 'package:flutter/services.dart';

/// The link that opened the app.
abstract interface class OpenedLink {
  /// The link that waits, once; null for none.
  Future<String?> take();
}

/// The links that `LinkActivity.kt` keeps.
class AndroidOpenedLink implements OpenedLink {
  const AndroidOpenedLink();

  static const _channel = MethodChannel('podkast/link');

  @override
  Future<String?> take() {
    return _channel.invokeMethod<String>('take');
  }
}
