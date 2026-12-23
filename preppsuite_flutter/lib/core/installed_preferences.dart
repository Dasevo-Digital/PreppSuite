import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'settings_file_store.dart';

/// The plugin's file, in the app's own folder. An earlier version of the
/// app goes on reading it, and finds it where it left it.
const installedSettingsFileName = 'shared_preferences.json';

/// Has an installed app on Windows and Linux keep its settings the way the
/// carried folder does (#480).
///
/// The plugin wrote straight into its one file there, without flushing: a
/// power cut in that moment left half of it, or none, and with it the
/// household's id was gone. On the phones and on macOS the system itself
/// keeps the settings, whole or not at all, and nothing changes.
///
/// Before the first setting is read, and before [startPortableData], which
/// takes an installation's settings into a new folder through whatever store
/// is in place. Reads nothing yet and cannot fail.
void useInstalledSettingsFile({
  bool? needed,
  Future<Directory> Function() directory = getApplicationSupportDirectory,
}) {
  if (!(needed ?? (Platform.isWindows || Platform.isLinux))) return;
  File? file;
  SharedPreferencesStorePlatform.instance = SettingsFileStore(
    () async => file ??= File(
      '${(await directory()).path}${Platform.pathSeparator}'
      '$installedSettingsFileName',
    ),
    createFolder: true,
  );
}
