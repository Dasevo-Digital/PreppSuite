import 'dart:io';

import 'settings_file_store.dart';

/// Keeps the settings in a file inside the portable folder.
///
/// Registered in place of the platform's own store, which is why the
/// twenty-six places that read a setting need to know nothing about any
/// of this.
///
/// A store of our own rather than pointing the platform's at another
/// directory, for one decisive reason: on macOS the platform store is
/// `NSUserDefaults`, which is not a file in a directory at all and cannot
/// be pointed anywhere. One implementation that behaves the same on all
/// three desktops is worth more than three that nearly do.
///
/// The file is JSON and deliberately readable. Somebody carrying this on
/// a stick can look at what is in it, and — since the app is to be given
/// away with its source — can see that there is nothing in it they were
/// not told about.
///
/// How it is written and what is kept beside it: [SettingsFileStore].
class PortablePreferencesStore extends SettingsFileStore {
  PortablePreferencesStore(
    File file, {
    super.waits,
    super.readBytes,
    super.rename,
  }) : super(() async => file);

  /// Opens the store in [directory], reading what is already there.
  ///
  /// Throws when settings are there and cannot be read. The caller then has
  /// no folder rather than an empty one (#496).
  static Future<PortablePreferencesStore> open(Directory directory) async {
    await directory.create(recursive: true);
    final store = PortablePreferencesStore(
      File('${directory.path}${Platform.pathSeparator}$fileName'),
    );
    await store.getAll();
    return store;
  }

  static const fileName = 'einstellungen.json';
}
