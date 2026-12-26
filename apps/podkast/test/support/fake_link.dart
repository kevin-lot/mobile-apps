import 'package:podkast/src/library/opened_link.dart';

/// Gives [link] once, as Android.
class FakeOpenedLink implements OpenedLink {
  FakeOpenedLink([this.link]);

  String? link;

  @override
  Future<String?> take() async {
    final taken = link;
    link = null;
    return taken;
  }
}
