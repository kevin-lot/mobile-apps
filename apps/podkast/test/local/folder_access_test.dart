import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/local/folder_access.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const access = AndroidFolderAccess();
  final calls = <List<Object?>>[];

  /// What Android answers on [channel].
  void answer(String channel, Object? result) {
    calls.clear();
    final method = MethodChannel(channel);
    messenger.setMockMethodCallHandler(method, (call) async {
      calls.add([call.method, call.arguments]);
      return result;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(method, null));
  }

  test('the images, with the address that Android gave', () async {
    const url =
        'content://com.android.externalstorage.documents/tree/'
        'primary%3APodcasts/document/primary%3APodcasts%2FMy%20Show%2Fcover.jpg';
    answer('podkast/folder_images', [
      {'folder': '/music/My Show', 'name': 'cover.jpg', 'url': url},
    ]);
    final [image] = await access.images('/music', subfolders: true);
    expect(image.folder, '/music/My Show');
    expect(image.name, 'cover.jpg');
    // Android finds the image, and its access, by this exact address.
    expect('${image.url}', url);
    expect(calls, [
      [
        'images',
        {'folder': '/music', 'subfolders': true},
      ],
    ]);
  });

  test('an image is read again only when its version changed', () async {
    final url = Uri.parse('content://folder/cover.jpg');
    answer('podkast/folder_images', {
      'bytes': Uint8List.fromList([1]),
      'version': '1-2',
    });
    final read = await access.read(url);
    expect(read.bytes, [1]);
    expect(read.version, '1-2');

    answer('podkast/folder_images', {'version': '1-2'});
    final again = await access.read(url, known: '1-2');
    expect((again.bytes, again.version), (null, '1-2'));
    expect(calls, [
      [
        'read',
        {'known': '1-2', 'url': '$url'},
      ],
    ]);
  });

  test('the picker opens at the current folder', () async {
    answer('podkast/folder', '/music/Other');
    expect(await access.pick(initialDirectory: '/music'), '/music/Other');
    expect(calls, [
      [
        'pick',
        {'current': '/music'},
      ],
    ]);
  });
}
