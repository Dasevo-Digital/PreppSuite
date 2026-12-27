#!/usr/bin/env python3
"""Does a package name the account it was built under? (#518)

Compilers write the folder of a source file into what they build, and a
home folder is called after its account. 3.2.0 went out with 185 such paths
in the Android translator and 222 in the Mac app, on GitHub for anybody to
read; tool/repo_privacy_check.sh looks at the repository only.

So this reads the raw bytes of every file in a package -- `strings` on a
Mac skips parts of a binary -- as ASCII and as UTF-16, and unpacks what is
packed inside: zip, apk, ipa, jar, tar, gzip, xz, bzip2, as deep as it goes.
A folder, an app bundle say, is taken as it lies. It looks for

    /Users/…        :\\Users\\…        /home/<name>/

and refuses the package on any of them. What it prints is the file and how
often, never the path, which would carry the name into the next log.

Exceptions are in ALLOWED below, each with its reason, and are counted out
loud. Usage:

  tool/package_path_check.py <package or folder> [...]

Exit status 0: nothing found, 1: found, 2: something could not be read.
"""

import bz2
import collections
import gzip
import io
import lzma
import os
import re
import sys
import tarfile
import zipfile
from pathlib import Path

DEPTH = 6  # packages within packages; more than that is no package
STREAMS = {b"\x1f\x8b": gzip.decompress, b"\xfd7zXZ\0": lzma.decompress,
           b"BZh": bz2.decompress}


def utf16(text):
    return re.escape(text.encode("utf-16-le"))


# `features/home/…` is the app's own folder for the home screen; its files
# are named in every build of the Dart side. No other relative path is let
# through: what precedes a path in a binary can be any byte.
_NAME = rb"[^/\\\x00-\x20\"'<>|:*?]{1,64}"
PATTERNS = [
    re.compile(rb"/Users/"),
    re.compile(rb":(?:\\+|/+)Users(?:\\+|/+)", re.IGNORECASE),
    re.compile(rb"(?<!features)/home/" + _NAME + rb"/"),
    re.compile(utf16("/Users/")),
    re.compile(rb":\x00(?:\\\x00)+" + utf16("Users") + rb"(?:\\\x00)+", re.IGNORECASE),
    re.compile(rb"(?<!" + utf16("features") + rb")" + utf16("/home/") +
               rb"(?:[^/\\\x00-\x20\"'<>|:*?]\x00){1,64}/\x00"),
]

# (file in the package, what stands at the hit, why it may stand there)
ALLOWED = [
    (r"(^|/)libtesseract\.so$", rb"/home/jitpack/",
     "Tesseract für Android kommt fertig gebaut von JitPack; das Konto ist "
     "das des Baudienstes"),
    (r"(^|/)PDFium\.framework/PDFium$", rb"/Users/runner/work/pdfium-binaries/",
     "PDFium für iPhone und iPad kommt fertig gebaut von pdfium-binaries; "
     "„runner“ heißt das Konto auf jedem Rechner von GitHub Actions"),
    (r"(^|/)libapp\.so$",
     rb"/home/test/[\x21-\x7e]*/\.dart_tool/flutter_build/dart_plugin_registrant\.dart",
     "Flutter schreibt die Adresse der erzeugten Registrierung in die App und "
     "lässt sich das nicht nehmen; das Konto des Linux-Rechners heißt "
     "allgemein „test“"),
]


class Check:
    def __init__(self):
        self.hits = collections.Counter()
        self.allowed = collections.Counter()
        self.unreadable = []
        self.files = 0

    def names(self, name):
        """A name with the account in it, which must not be printed either."""
        return re.sub(r"(Users[/\\]+|home/)[^/\\]+", r"\1<Name>", name)

    def data(self, name, data, depth=0):
        self.files += 1
        # The name counts like the contents: an archive can carry a path in it.
        self.look(name, name.encode("utf-8", "surrogateescape"))
        # Archives by what is in them: read as they lie, whatever they keep
        # uncompressed would be found twice, once without the file's name.
        if not (data.startswith((b"PK\x03\x04", *STREAMS)) or data[257:262] == b"ustar"):
            self.look(name, data)
        try:
            self.inside(name, data, depth)
        except (OSError, EOFError, RuntimeError, ValueError, NotImplementedError,
                lzma.LZMAError, zipfile.BadZipFile, tarfile.TarError) as error:
            self.unreadable.append(f"{self.names(name)}: {type(error).__name__}")

    def look(self, name, data):
        seen = set()
        for pattern in PATTERNS:
            for match in pattern.finditer(data):
                if match.start() in seen:
                    continue
                seen.add(match.start())
                reason = next((why for file, path, why in ALLOWED
                               if re.search(file, name)
                               and re.compile(path).match(data, match.start())), None)
                if reason:
                    self.allowed[(self.names(name), reason)] += 1
                else:
                    self.hits[self.names(name)] += 1

    def inside(self, name, data, depth):
        if depth > DEPTH:
            raise ValueError("zu tief verschachtelt")
        if data.startswith(b"PK\x03\x04"):
            with zipfile.ZipFile(io.BytesIO(data)) as archive:
                self.look(name, archive.comment)
                for member in archive.infolist():
                    # A Windows zip separates with backslashes.
                    inner = member.filename.replace("\\", "/")
                    if not inner.endswith("/"):
                        self.data(f"{name}: {inner}", archive.read(member), depth + 1)
            return
        unpack = next((f for magic, f in STREAMS.items() if data.startswith(magic)), None)
        if unpack:
            self.data(name, unpack(data), depth + 1)
        elif data[257:262] == b"ustar":
            with tarfile.open(fileobj=io.BytesIO(data)) as archive:
                for member in archive:
                    inner = f"{name}: {member.name}"
                    if member.linkname:
                        self.look(inner, member.linkname.encode("utf-8", "surrogateescape"))
                    if member.isfile():
                        self.data(inner, archive.extractfile(member).read(), depth + 1)
        elif data.startswith((b"\x28\xb5\x2f\xfd", b"7z\xbc\xaf\x27\x1c", b"xar!")):
            # Said, not passed over: what cannot be opened was not checked.
            raise ValueError("Packformat, das hier nicht geöffnet wird")

    def path(self, path):
        path = Path(path)
        if path.is_dir():
            for folder, folders, files in os.walk(path):
                for entry in sorted(folders + files):
                    file = Path(folder, entry)
                    name = str(file.relative_to(path))
                    if file.is_symlink():
                        self.look(name, os.readlink(file).encode("utf-8", "surrogateescape"))
                    elif file.is_file():
                        self.data(name, file.read_bytes())
        else:
            self.data("", path.read_bytes())


def check(path):
    """Prints what one package says; returns the exit status for it."""
    print(f"== {Path(path).name} ==")
    result = Check()
    try:
        result.path(path)
    except OSError as error:
        result.unreadable.append(error.strerror or type(error).__name__)
    if not result.files and not result.unreadable:
        result.unreadable.append("keine Datei darin")
    for (name, reason), count in sorted(result.allowed.items()):
        print(f"  ausgenommen: {name.strip(': ') or 'die Datei'}, {count}-mal – {reason}")
    for name, count in sorted(result.hits.items()):
        print(f"  FEHLER: {name.strip(': ') or 'die Datei'} nennt einen Benutzerordner, {count}-mal")
    for problem in result.unreadable:
        print(f"  FEHLER: nicht gelesen: {problem.strip(': ')}")
    if result.hits:
        return 1
    if result.unreadable:
        return 2
    print(f"  kein Benutzerordner in {result.files} Dateien")
    return 0


if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1].startswith("-"):
        print(__doc__, file=sys.stderr)
        sys.exit(2)
    sys.exit(max([check(path) for path in sys.argv[1:]]))
