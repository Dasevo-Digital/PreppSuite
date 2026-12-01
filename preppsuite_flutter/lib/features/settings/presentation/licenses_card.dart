import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../l10n/generated/app_localizations.dart';

/// Opens Flutter's licence page: every Dart and Flutter package Flutter
/// lists by itself, and what `registerThirdPartyLicenses` adds -- the
/// native libraries, fonts and data (#354).
class LicensesCard extends StatelessWidget {
  const LicensesCard({super.key, this.packageInfo});

  /// Injectable for widget tests, like the one of `VersionInfoCard`.
  final Future<PackageInfo>? packageInfo;

  Future<String?> _version(AppLocalizations l10n) async {
    try {
      final info = await (packageInfo ?? PackageInfo.fromPlatform());
      return l10n.settingsVersionInfoAppValue(info.version, info.buildNumber);
    } on Object {
      // The page opens without a version rather than not at all.
      return null;
    }
  }

  Future<void> _open(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final version = await _version(l10n);
    if (!context.mounted) return;
    showLicensePage(
      context: context,
      applicationName: l10n.appTitle,
      applicationVersion: version,
      applicationLegalese: l10n.settingsLicensesLegalese,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.gavel_outlined),
        title: Text(l10n.settingsLicensesTitle),
        subtitle: Text(l10n.settingsLicensesHint),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _open(context),
      ),
    );
  }
}
