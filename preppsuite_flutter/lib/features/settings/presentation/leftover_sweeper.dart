import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/temporary_files.dart';
import '../../downloads/application/download_folder.dart';
import '../../incoming_files/application/incoming_file_store.dart';

/// Removes what earlier runs handed on or left half done, a little after
/// the household has opened (#325). Draws nothing.
///
/// The files the share sheet was given (`ShareStaging`), partial archives
/// untouched for a month, and copies of files handed to the app. None of it
/// is urgent, and the first seconds belong to the screen somebody opened
/// the app for.
class LeftoverSweeper extends StatefulWidget {
  const LeftoverSweeper({super.key});

  static const delay = Duration(seconds: 45);

  @override
  State<LeftoverSweeper> createState() => _LeftoverSweeperState();
}

class _LeftoverSweeperState extends State<LeftoverSweeper> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(LeftoverSweeper.delay, () {
      unawaited(_sweep());
    });
  }

  Future<void> _sweep() async {
    // Both keep quiet about what they cannot remove: next start.
    await const ShareStaging().sweep();
    await const DownloadFolder().removeStaleParts();
    // What the system copied for the app and nobody answered about (#533).
    if (Platform.isIOS) {
      final documents = await getApplicationDocumentsDirectory();
      await sweepIncomingCopies(Directory(p.join(documents.path, 'Inbox')));
    } else if (Platform.isMacOS) {
      await sweepIncomingCopies(
        Directory(p.join(Directory.systemTemp.path, 'Drops')),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
