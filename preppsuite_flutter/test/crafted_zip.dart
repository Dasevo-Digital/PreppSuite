import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart' show getCrc32;

/// One entry of a [craftedZip], written as given: the encoder of the
/// archive package has no way to claim what is not so.
class CraftedEntry {
  const CraftedEntry(
    this.name,
    this.stored, {
    required this.length,
    required this.crc,
    this.deflated = false,
    this.mode = 0x81a4,
  });

  /// [text] as it stands.
  factory CraftedEntry.text(String name, String text) {
    final bytes = utf8.encode(text);
    return CraftedEntry(
      name,
      bytes,
      length: bytes.length,
      crc: getCrc32(bytes),
    );
  }

  /// A symbolic link whose target is [megabytes] of zeros, deflated to a
  /// thousandth of that.
  factory CraftedEntry.hugeLink(String name, {required int megabytes}) {
    final block = Uint8List(1024 * 1024);
    final deflated = BytesBuilder(copy: false);
    final sink = ZLibEncoder(raw: true)
        .startChunkedConversion(ByteConversionSink.withCallback(deflated.add));
    var crc = 0;
    for (var i = 0; i < megabytes; i++) {
      sink.add(block);
      crc = getCrc32(block, crc);
    }
    sink.close();
    return CraftedEntry(
      name,
      deflated.takeBytes(),
      length: megabytes * block.length,
      crc: crc,
      deflated: true,
      mode: 0xa1ff,
    );
  }

  final String name;

  /// What stands in the file.
  final List<int> stored;

  /// What it says it unpacks to.
  final int length;
  final int crc;
  final bool deflated;

  /// The Unix mode; `0xa...` is a symbolic link.
  final int mode;
}

/// A ZIP holding [entries], followed by [padding] more entries in the
/// directory that all name the last one's data.
Uint8List craftedZip(List<CraftedEntry> entries, {int padding = 0}) {
  final out = BytesBuilder();
  final directory = BytesBuilder();
  void u16(BytesBuilder to, int value) =>
      to.add([value & 0xff, value >> 8 & 0xff]);
  void u32(BytesBuilder to, int value) {
    u16(to, value & 0xffff);
    u16(to, value >> 16 & 0xffff);
  }

  void header(BytesBuilder to, CraftedEntry entry) {
    u16(to, 20); // version needed
    u16(to, 0); // flags
    u16(to, entry.deflated ? 8 : 0);
    u32(to, 0); // time and date
    u32(to, entry.crc);
    u32(to, entry.stored.length);
    u32(to, entry.length);
    u16(to, utf8.encode(entry.name).length);
    u16(to, 0); // extra field
  }

  var last = Uint8List(0);
  for (final entry in entries) {
    final offset = out.length;
    final name = utf8.encode(entry.name);
    u32(out, 0x04034b50);
    header(out, entry);
    out
      ..add(name)
      ..add(entry.stored);

    final line = BytesBuilder();
    u32(line, 0x02014b50);
    u16(line, 0x0314); // made on Unix, so the mode counts
    header(line, entry);
    u16(line, 0); // comment
    u16(line, 0); // disk
    u16(line, 0); // internal attributes
    u32(line, entry.mode << 16);
    u32(line, offset);
    line.add(name);
    last = line.takeBytes();
    directory.add(last);
  }
  for (var i = 0; i < padding; i++) {
    directory.add(last);
  }

  final count = (entries.length + padding) & 0xffff;
  final offset = out.length;
  final length = directory.length;
  out.add(directory.takeBytes());
  u32(out, 0x06054b50);
  u16(out, 0);
  u16(out, 0);
  u16(out, count);
  u16(out, count);
  u32(out, length);
  u32(out, offset);
  u16(out, 0);
  return out.takeBytes();
}
