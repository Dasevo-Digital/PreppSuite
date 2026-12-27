import 'package:archive/archive.dart';

/// The most entries a ZIP from somebody else may hold: an EPUB, or a pack
/// of first aid videos.
const maxZipEntries = 4096;

/// Refuses a ZIP of more than [max] entries before it is decoded.
///
/// `ZipDecoder` hands the entries over only once it has built every one of
/// them, so a limit on what it returns comes too late: a directory of 47
/// bytes an entry costs some 650 bytes an entry in memory, and a file of
/// 70 MB took 950. This walks the directory without keeping any of it.
///
/// Throws [ArchiveLimitException], as the decoder does itself for a
/// symbolic link whose target is too large. That one can only be refused
/// in there: the decoder unpacks the target of every link while it reads
/// the directory, whatever the caller checks afterwards (#512).
void checkZipEntryCount(InputStream input, {int max = maxZipEntries}) {
  var count = 0;
  for (final _ in ZipDirectory().headers(input, files: false)) {
    if (++count > max) {
      throw ArchiveLimitException('zip: more than the $max entries allowed');
    }
  }
}
