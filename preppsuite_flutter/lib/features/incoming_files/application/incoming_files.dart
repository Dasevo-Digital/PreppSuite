import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'incoming_file.dart';

/// The files waiting to be looked at, in the order they came (#533).
///
/// The native side collects what the system hands it, also before Dart
/// runs, and says `arrived`; Dart fetches with `take`. Nothing is opened
/// here: `IncomingFileIntake` does that once the household is on screen
/// and no gate stands in front of it.
class IncomingFiles extends ChangeNotifier {
  IncomingFiles();

  static final instance = IncomingFiles();

  static const channel = MethodChannel('preppsuite/incoming');

  /// More than anybody opens at once on purpose. Each is asked about on
  /// its own, and another app can hand over as many as it likes.
  static const most = 20;

  final _waiting = Queue<IncomingFile>();

  bool get isEmpty => _waiting.isEmpty;
  int get length => _waiting.length;

  IncomingFile take() => _waiting.removeFirst();

  void add(Iterable<IncomingFile> files) {
    final before = _waiting.length;
    _waiting.addAll(files.take(most - before));
    if (_waiting.length > before) notifyListeners();
  }

  /// Listens for files, and fetches the ones the app was started with.
  void listen() {
    channel.setMethodCallHandler((call) async {
      if (call.method == 'arrived') await _fetch();
    });
    unawaited(_fetch());
  }

  Future<void> _fetch() async {
    final List<Object?>? files;
    try {
      files = await channel.invokeListMethod<Object?>('take');
    } on MissingPluginException {
      // Linux and Windows hand over by drag alone; and a widget test.
      return;
    } on PlatformException {
      return;
    }
    add([
      for (final file in files ?? const <Object?>[])
        if (file case {
          'location': final String location,
          'name': final String name,
        })
          IncomingFile(
            location: location,
            name: name,
            isCopy: file['copy'] == true,
          ),
    ]);
  }
}
