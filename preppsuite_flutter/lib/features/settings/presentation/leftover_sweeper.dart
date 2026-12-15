import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/temporary_files.dart';
import '../../downloads/application/download_folder.dart';

/// Removes what earlier runs handed on or left half done, a little after
/// the household has opened (#325). Draws nothing.
///
/// The files the share sheet was given (`ShareStaging`) and partial
/// archives untouched for a month. Neither is urgent, and the first
/// seconds belong to the screen somebody opened the app for.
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
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
