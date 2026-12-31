import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The channels of an engine with no screen come from plugins, that Flutter adds
/// to each engine: decisions 0007 and 0008 of design/podkast/decision.
void main() {
  const plugin = 'plugins/podcasts_folder';

  String read(String path) {
    return File(path).readAsStringSync();
  }

  test(
    'the app depends on the folder plugin',
    () {
      expect(
        read('pubspec.yaml'),
        contains('podcasts_folder:\n    path: $plugin\n'),
      );
    },
  );

  test(
    'the plugin gives FolderPlugin to Android',
    () {
      final pubspec = read('$plugin/pubspec.yaml');
      expect(
        pubspec,
        contains('package: me.kevinlot.podkast.folder\n'),
      );
      expect(
        pubspec,
        contains('pluginClass: FolderPlugin\n'),
      );
    },
  );

  test(
    'FolderPlugin answers on the channel of AndroidFolderAccess',
    () {
      final kotlin = read(
        '$plugin/android/src/main/kotlin/me/kevinlot/podkast/folder/'
        'FolderPlugin.kt',
      );
      final dart = read('lib/src/local/folder_access.dart');
      expect(kotlin, contains('"podkast/folder"'));
      expect(
        dart,
        contains("MethodChannel('podkast/folder')"),
      );
    },
  );

  test(
    'the download service is a plugin too',
    () {
      const downloads = 'plugins/download_service';
      expect(
        read('pubspec.yaml'),
        contains('download_service:\n    path: $downloads\n'),
      );
      expect(
        read('$downloads/pubspec.yaml'),
        contains('pluginClass: DownloadsPlugin\n'),
      );
      final kotlin = read(
        '$downloads/android/src/main/kotlin/me/kevinlot/podkast/downloads/'
        'DownloadsPlugin.kt',
      );
      expect(kotlin, contains('"podkast/downloads"'));
      expect(
        read('android/app/src/main/kotlin/me/kevinlot/podkast/MainActivity.kt'),
        isNot(contains('"podkast/downloads"')),
      );
    },
  );

  test(
    'Android backs nothing up: the app has its own backup',
    () {
      final manifest = read('android/app/src/main/AndroidManifest.xml');
      expect(
        manifest,
        contains('android:allowBackup="false"'),
      );
      expect(
        manifest,
        contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
      );
    },
  );

  test(
    'no Application class adds the plugin one time only',
    () {
      final manifest = read('android/app/src/main/AndroidManifest.xml');
      expect(
        manifest,
        isNot(
          contains(
            RegExp('<application[^>]*android:name='),
          ),
        ),
      );
      final app = Directory('android/app/src/main/kotlin')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.readAsStringSync().contains('FolderPlugin()'));
      expect(app, isEmpty);
    },
  );
}
