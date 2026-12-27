import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/resource_limits.dart';
import '../../knowledge/application/personal_document_text.dart'
    show personalDocumentByteLimit;
import '../../maps/application/map_archive_access.dart' show openMapArchive;
import '../../maps/application/pmtiles_archive.dart' show ByteRangeSource;

/// A file another app, the file manager or a drag handed to this one
/// (#533).
@immutable
class IncomingFile {
  const IncomingFile({
    required this.location,
    required this.name,
    this.isCopy = false,
  });

  /// A path or a handle, as in `PickedStorage.value`.
  final String location;

  /// The file name the other side gave. Untrusted; [checkIncomingFile]
  /// answers one that can be shown and stored.
  final String name;

  /// Whether [location] is a copy the system made for this app alone and
  /// never removes by itself: iOS puts one into `Documents/Inbox`, macOS
  /// writes a promised file into the temporary folder.
  final bool isCopy;
}

/// Which of the app's imports a file belongs to.
enum IncomingFileKind { places, inventory, document, archive, map, backup }

/// Why a file is turned away.
enum IncomingFileRefusal {
  /// Nothing the app reads.
  unknown,

  /// The name says one thing and the content another, or there is none.
  damaged,

  /// Above what the import of its kind takes.
  tooLarge,

  /// Gone, or no longer allowed.
  unreadable,
}

/// What [checkIncomingFile] found: a [kind], or why there is none.
@immutable
class IncomingFileCheck {
  const IncomingFileCheck.accepted(this.kind, this.name)
    : refusal = null,
      maxBytes = null;

  const IncomingFileCheck.refused(this.refusal, this.name, {this.maxBytes})
    : kind = null;

  final IncomingFileKind? kind;
  final IncomingFileRefusal? refusal;

  /// Safe to show and to use as a file name; ends in the extension its
  /// content calls for.
  final String name;

  /// The limit a file [IncomingFileRefusal.tooLarge] is above.
  final int? maxBytes;
}

/// How much of a file is looked at to tell what it is.
const incomingFileHeadBytes = 4096;

/// Looks at [file] without reading it whole: what it is, by its content
/// and its name, and whether it is within the limit of its import.
///
/// The imports check again while they read. This is the one place that
/// decides which of them a file from outside gets to.
Future<IncomingFileCheck> checkIncomingFile(
  IncomingFile file, {
  @visibleForTesting
  Future<ByteRangeSource> Function(String location) open = openMapArchive,
}) async {
  final name = safeIncomingName(file.name);
  try {
    final source = await open(file.location);
    try {
      final head = await source.read(0, incomingFileHeadBytes);
      final found = _identify(name, head);
      if (found == null) {
        return IncomingFileCheck.refused(
          _knownExtensions.contains(_extension(name))
              ? IncomingFileRefusal.damaged
              : IncomingFileRefusal.unknown,
          name,
        );
      }
      final limit = switch (found.kind) {
        IncomingFileKind.places || IncomingFileKind.inventory => maxImportBytes,
        IncomingFileKind.document => personalDocumentByteLimit(),
        // Read in pieces; the backup has budgets of its own.
        IncomingFileKind.archive ||
        IncomingFileKind.map ||
        IncomingFileKind.backup => null,
      };
      // One byte past the limit says it, without asking anybody for a
      // length: Android has none to give for some files.
      if (limit != null && (await source.read(limit, 1)).isNotEmpty) {
        return IncomingFileCheck.refused(
          IncomingFileRefusal.tooLarge,
          name,
          maxBytes: limit,
        );
      }
      return IncomingFileCheck.accepted(
        found.kind,
        found.extensions.contains(_extension(name))
            ? name
            : '$name.${found.extensions.first}',
      );
    } finally {
      await source.close();
    }
  } on Object {
    return IncomingFileCheck.refused(IncomingFileRefusal.unreadable, name);
  }
}

const _placeExtensions = ['gpx', 'kml', 'xml'];
const _knownExtensions = {
  'gpx',
  'kml',
  'csv',
  'pdf',
  'epub',
  'md',
  'markdown',
  'zim',
  'pmtiles',
  'preppsuite',
};

/// The kind of a file called [name] that begins with [head], and the
/// extensions that go with it; the first is given to a file without one.
///
/// The content decides where it has a signature. A messenger hands files
/// on as `application/octet-stream` and under names of its own, and a name
/// alone is what an attacker picks.
({IncomingFileKind kind, List<String> extensions})? _identify(
  String name,
  Uint8List head,
) {
  if (head.isEmpty) return null;
  final extension = _extension(name);
  final text = latin1.decode(head);

  if (text.startsWith('PSBACKUP')) {
    return (
      kind: IncomingFileKind.backup,
      extensions: const ['preppsuite'],
    );
  }
  if (text.startsWith('ZIM\x04')) {
    return (kind: IncomingFileKind.archive, extensions: const ['zim']);
  }
  if (text.startsWith('PMTiles')) {
    return (kind: IncomingFileKind.map, extensions: const ['pmtiles']);
  }
  // Within the first kilobyte, which is where readers accept it.
  if (text.indexOf('%PDF-') case >= 0 && < 1024) {
    return (kind: IncomingFileKind.document, extensions: const ['pdf']);
  }
  if (text.startsWith('PK\x03\x04')) {
    // Its first entry says what it is; some writers leave that out. Not
    // any other ZIP: an app, an office document, a KMZ.
    return text.contains('application/epub+zip') || extension == 'epub'
        ? (kind: IncomingFileKind.document, extensions: const ['epub'])
        : null;
  }

  // What is left are texts, and those have no zero bytes unless a
  // spreadsheet wrote UTF-16.
  final utf16 = text.startsWith('\xFF\xFE') || text.startsWith('\xFE\xFF');
  if (!utf16 && head.contains(0)) return null;
  final plain = text.replaceAll('\x00', '').toLowerCase();

  // Before format 3 a backup was JSON, and began with this.
  if (plain.contains('"preppsuitebackup"') &&
      plain.trimLeft().startsWith('{')) {
    return (
      kind: IncomingFileKind.backup,
      extensions: const ['preppsuite', 'json'],
    );
  }
  if (plain.contains('<gpx')) {
    return (kind: IncomingFileKind.places, extensions: _placeExtensions);
  }
  if (plain.contains('<kml')) {
    return (
      kind: IncomingFileKind.places,
      extensions: const ['kml', 'gpx', 'xml'],
    );
  }
  return switch (extension) {
    'csv' => (kind: IncomingFileKind.inventory, extensions: const ['csv']),
    'md' || 'markdown' => (
      kind: IncomingFileKind.document,
      extensions: const ['md', 'markdown'],
    ),
    _ => null,
  };
}

String _extension(String name) {
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? '' : name.substring(dot + 1).toLowerCase();
}

/// [name] as something to show and to store under: one line, without a
/// path, without characters that hide or turn round what it says, and not
/// longer than a file name may be.
@visibleForTesting
String safeIncomingName(String name) {
  var safe = name
      .replaceAll(
        // Control characters, and the marks that change the direction of
        // text: with one, "plan\u202Efdp.bat" reads as a PDF.
        RegExp(
          '[\u0000-\u001F\u007F-\u009F\u061C\u200B-\u200F'
          '\u2028-\u202E\u2060-\u206F\uFEFF]',
        ),
        '',
      )
      .replaceAll(RegExp(r'[/\\:*?"<>|]'), '_')
      .trim()
      .replaceAll(RegExp(r'^\.+|[. ]+$'), '');
  if (safe.length > 120) {
    final extension = _extension(safe);
    final tail = extension.isEmpty || extension.length > 12
        ? ''
        : '.$extension';
    safe = safe.substring(0, 120 - tail.length).trimRight() + tail;
  }
  return safe.isEmpty ? 'PreppSuite' : safe;
}
