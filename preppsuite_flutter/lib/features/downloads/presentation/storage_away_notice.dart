import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

/// Says that a file is on a drive that is not connected, and connects it
/// when asked (#523).
///
/// The map and the archives used to be "unreadable" then, with nothing to
/// do but pick them again. The app does not connect a drive by itself; see
/// `connectStorage`.
class StorageAwayNotice extends StatefulWidget {
  const StorageAwayNotice({super.key, required this.onConnect});

  /// Connects the drive and opens the file; answers whether that worked.
  final Future<bool> Function() onConnect;

  @override
  State<StorageAwayNotice> createState() => _StorageAwayNoticeState();
}

class _StorageAwayNoticeState extends State<StorageAwayNotice> {
  bool _connecting = false;
  bool _failed = false;

  Future<void> _connect() async {
    setState(() {
      _connecting = true;
      _failed = false;
    });
    var connected = false;
    try {
      connected = await widget.onConnect();
    } finally {
      // Gone already when it worked: what it stood in for is there.
      if (mounted) {
        setState(() {
          _connecting = false;
          _failed = !connected;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _failed ? l10n.storageConnectFailed : l10n.storageAway,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: _connecting ? null : _connect,
          icon: _connecting
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.power_outlined, size: 18),
          label: Text(l10n.storageConnectAction),
        ),
      ],
    );
  }
}
