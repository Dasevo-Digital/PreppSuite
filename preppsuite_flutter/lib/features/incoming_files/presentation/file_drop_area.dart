import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../../../l10n/generated/app_localizations.dart';
import '../application/incoming_file.dart';
import '../application/incoming_files.dart';

/// Takes files dragged into the window on a computer (#533).
///
/// Around the whole app, outside the gates: a locked window takes the file
/// as well and says nothing about it, and `IncomingFileIntake` asks once
/// the lock is open. What a drop does does not depend on where it lands.
class FileDropArea extends StatefulWidget {
  const FileDropArea({super.key, required this.child});

  final Widget child;

  static bool get supported =>
      !kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux);

  @override
  State<FileDropArea> createState() => _FileDropAreaState();
}

class _FileDropAreaState extends State<FileDropArea> {
  bool _hovering = false;

  Future<void> _dropped(List<DropItem> items) async {
    IncomingFiles.instance.add([
      for (final item in items)
        // A folder is no file, and a link dragged out of a browser under
        // Linux arrives here with its address for a path.
        if (item is! DropItemDirectory &&
            await FileSystemEntity.isFile(item.path))
          IncomingFile(
            location: item.path,
            name: p.basename(item.path),
            isCopy: item.fromPromise,
          ),
    ]);
  }

  void _hover(bool hovering) {
    if (mounted && hovering != _hovering) {
      setState(() => _hovering = hovering);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!FileDropArea.supported) return widget.child;
    return DropTarget(
      onDragEntered: (_) => _hover(true),
      onDragExited: (_) => _hover(false),
      onDragDone: (details) => _dropped(details.files),
      child: Stack(
        fit: StackFit.expand,
        children: [widget.child, if (_hovering) const _DropHint()],
      ),
    );
  }
}

class _DropHint extends StatelessWidget {
  const _DropHint();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.08),
          border: Border.all(color: colors.primary, width: 3),
        ),
        child: Center(
          child: Material(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                AppLocalizations.of(context)!.incomingFileDrop,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
