import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../knowledge/application/article_document.dart';
import '../../knowledge/presentation/article_reader_screen.dart';
import '../application/privacy_policy.dart';

/// "Datenschutz" under "Über PreppSuite" (#425).
///
/// App Store review asks for the privacy policy to be easy to reach inside
/// the app; this is where the other facts about the app are.
class PrivacyPolicyCard extends StatelessWidget {
  const PrivacyPolicyCard({
    super.key,
    this.address = privacyPolicyAddress,
    this.launch,
  });

  /// The published copy, from the build (see [privacyPolicyAddress]).
  final String address;

  /// Injectable for tests; the browser otherwise.
  final Future<bool> Function(Uri uri)? launch;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.privacy_tip_outlined),
        title: Text(l10n.privacyPolicyTitle),
        subtitle: Text(l10n.privacyPolicyCardBody),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                PrivacyPolicyScreen(address: address, launch: launch),
          ),
        ),
      ),
    );
  }
}

/// The notes in the app's language, from the asset that came with it.
///
/// Nothing here needs a network: the text is part of the app. Only the
/// published copy is online, and it is opened in the browser when its
/// button is tapped, never before.
class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({
    super.key,
    this.address = privacyPolicyAddress,
    this.launch,
  });

  final String address;
  final Future<bool> Function(Uri uri)? launch;

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  final _scroll = ScrollController();
  Future<List<ArticleBlock>>? _blocks;
  String? _asset;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Read again when the language changes underneath, as it can from the
    // settings beside this page.
    final asset = privacyPolicyAsset(
      Localizations.localeOf(context).languageCode,
    );
    if (asset == _asset) return;
    _asset = asset;
    // Not kept by the bundle: the page is opened now and then, and the
    // text need not stay in memory after it is closed.
    _blocks = DefaultAssetBundle.of(
      context,
    ).loadString(asset, cache: false).then(parsePrivacyPolicy);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _open(Uri uri) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    bool opened;
    try {
      opened = await (widget.launch ?? _inBrowser)(uri);
    } on Object {
      opened = false;
    }
    if (!opened) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.privacyPolicyOpenFailed(_shown(uri)))),
      );
    }
  }

  static Future<bool> _inBrowser(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  /// The address as it reads, without the scheme, so nobody has to trust
  /// a label.
  static String _shown(Uri uri) =>
      '${uri.host}${uri.path == '/' ? '' : uri.path}';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final online = privacyPolicyOnlineUri(widget.address);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyPolicyTitle)),
      body: FutureBuilder<List<ArticleBlock>>(
        future: _blocks,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.privacyPolicyLoadFailed),
              ),
            );
          }
          final blocks = snapshot.data;
          if (blocks == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final lead = online == null ? 0 : 1;
          return Scrollbar(
            controller: _scroll,
            child: SelectionArea(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                itemCount: blocks.length + lead,
                itemBuilder: (context, index) {
                  if (online != null && index == 0) {
                    return Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: FilledButton.tonalIcon(
                          onPressed: () => _open(online),
                          icon: const Icon(Icons.open_in_new),
                          label: Text(
                            '${l10n.privacyPolicyOnline}: ${_shown(online)}',
                          ),
                        ),
                      ),
                    );
                  }
                  return ArticleBlockView(
                    block: blocks[index - lead],
                    // The notes carry no links; nothing in them is followed.
                    onFollow: (_) async {},
                    imageMissing: '',
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
