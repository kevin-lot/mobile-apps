import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The folder channel must come from a plugin: Flutter adds it to each engine.
/// Decision: design/podkast/decision/0007-folder-plugin.md.
void main() {
  const plugin = 'plugins/podcasts_folder';

  String read(String path) => File(path).readAsStringSync();

  test('the app depends on the folder plugin', () {
    expect(
      read('pubspec.yaml'),
      contains('podcasts_folder:\n    path: $plugin\n'),
    );
  });

  test('the plugin gives FolderPlugin to Android', () {
    final pubspec = read('$plugin/pubspec.yaml');
    expect(pubspec, contains('package: me.kevinlot.podkast.folder\n'));
    expect(pubspec, contains('pluginClass: FolderPlugin\n'));
  });

  test('FolderPlugin answers on the channel of AndroidFolderAccess', () {
    final kotlin = read(
      '$plugin/android/src/main/kotlin/me/kevinlot/podkast/folder/'
      'FolderPlugin.kt',
    );
    final dart = read('lib/src/local/folder_access.dart');
    expect(kotlin, contains('"podkast/folder"'));
    expect(dart, contains("MethodChannel('podkast/folder')"));
  });

  test('no Application class adds the plugin one time only', () {
    final manifest = read('android/app/src/main/AndroidManifest.xml');
    expect(manifest, isNot(contains(RegExp('<application[^>]*android:name='))));
    final app = Directory('android/app/src/main/kotlin')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.readAsStringSync().contains('FolderPlugin()'));
    expect(app, isEmpty);
  });
}
