/// The privacy notes the app carries with it (#425).
///
/// App Store review wants the privacy policy reachable inside the app, and
/// an app that is meant to work without a network cannot send somebody to
/// a web page for it. So the text is an asset, one per language, and the
/// German one is word for word `docs/datenschutz.md` --
/// `privacy_policy_text_test.dart` holds the two together and checks that
/// every host the code asks is named in all three.
///
/// The text is a small part of Markdown -- headings, paragraphs, lists,
/// bold and code -- and is turned into the blocks the built-in article
/// reader already draws, rather than into a renderer of its own.
library;

import '../../knowledge/application/article_document.dart';

/// Where a published copy of the notes lives, given at build time
/// (`--dart-define=PREPPSUITE_PRIVACY_URL=https://…`).
///
/// The text in the app names no controller: the repository is public and
/// carries no names or addresses. The copy that does is the one the store
/// entry links to, and a build that knows its address shows it under
/// "Fassung im Netz". Without the define there is no link at all.
const privacyPolicyAddress = String.fromEnvironment('PREPPSUITE_PRIVACY_URL');

/// [address] as a link worth offering: https with a host, or nothing.
///
/// Anything else is a build mistake, and a button that opens a mistake --
/// or another app's scheme -- is worse than no button.
Uri? privacyPolicyOnlineUri([String address = privacyPolicyAddress]) {
  final uri = Uri.tryParse(address.trim());
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
  return uri;
}

/// The languages the notes are written in.
const privacyPolicyLanguages = {'de', 'en', 'es'};

/// The asset for [languageCode]; English where there is no text of its
/// own.
String privacyPolicyAsset(String languageCode) {
  final code = privacyPolicyLanguages.contains(languageCode)
      ? languageCode
      : 'en';
  return 'assets/privacy/$code.md';
}

/// [markdown] as the article reader's blocks.
///
/// Only what the notes use: `#` headings, paragraphs, `- ` list entries
/// (continued by lines indented two spaces), `**bold**` and `` `code` ``.
/// A line break inside a paragraph is a space, as in Markdown.
List<ArticleBlock> parsePrivacyPolicy(String markdown) {
  final blocks = <ArticleBlock>[];
  final paragraph = <String>[];
  String? listEntry;

  void flush() {
    if (paragraph.isNotEmpty) {
      blocks.add(ArticleParagraph(privacyPolicyText(paragraph.join(' '))));
      paragraph.clear();
    }
    final entry = listEntry;
    if (entry != null) {
      blocks.add(
        ArticleListEntry(
          text: privacyPolicyText(entry),
          depth: 0,
          marker: '•',
        ),
      );
      listEntry = null;
    }
  }

  for (final raw in markdown.split('\n')) {
    final line = raw.trimRight();
    if (line.trim().isEmpty) {
      flush();
      continue;
    }
    final heading = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(line);
    if (heading != null) {
      flush();
      blocks.add(
        ArticleHeading(
          level: heading.group(1)!.length,
          text: privacyPolicyText(heading.group(2)!.trim()),
        ),
      );
      continue;
    }
    if (line.startsWith('- ')) {
      flush();
      listEntry = line.substring(2).trim();
      continue;
    }
    final entry = listEntry;
    if (entry != null && line.startsWith('  ')) {
      listEntry = '$entry ${line.trim()}';
      continue;
    }
    if (entry != null) flush();
    paragraph.add(line.trim());
  }
  flush();
  return blocks;
}

/// One run of text with its `**bold**` and `` `code` `` taken apart.
ArticleText privacyPolicyText(String source) {
  final spans = <ArticleSpan>[];
  final pattern = RegExp(r'\*\*(.+?)\*\*|`([^`]+)`');
  var at = 0;
  for (final match in pattern.allMatches(source)) {
    if (match.start > at) {
      spans.add(ArticleSpan(source.substring(at, match.start)));
    }
    final bold = match.group(1);
    if (bold != null) {
      // Code inside bold is not used; bold is drawn as it stands.
      spans.add(ArticleSpan(bold, bold: true));
    } else {
      spans.add(ArticleSpan(match.group(2)!, code: true));
    }
    at = match.end;
  }
  if (at < source.length) spans.add(ArticleSpan(source.substring(at)));
  return ArticleText(spans);
}
