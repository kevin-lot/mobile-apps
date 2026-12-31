/// Which folder holds the podcasts on the device.
library;

import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_storage/settings.dart';

import '../models/paths.dart';

/// The key of the folder in `shared_preferences`. A restore reads it too.
const localFolderKey = SettingKey('local.folder');

/// Remembers which folder holds the local podcasts. None before the user picks
/// one.
abstract interface class FolderPreference {
  Future<RootFolder?> load();

  /// Null: no folder any more.
  Future<void> save(RootFolder? folder);
}

class SharedPreferencesFolderPreference implements FolderPreference {
  SharedPreferencesFolderPreference({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<RootFolder?> load() async {
    return RootFolder.tryParse(await _preferences.getString(localFolderKey.value));
  }

  @override
  Future<void> save(RootFolder? folder) {
    return folder == null
        ? _preferences.remove(localFolderKey.value)
        : _preferences.setString(localFolderKey.value, folder.value);
  }
}
