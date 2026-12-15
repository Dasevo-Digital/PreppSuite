#!/usr/bin/env python3
"""Publishes a built release folder on Gitea, called by tool/release.sh.

    tool/release_publish.py <release folder> <version>

    RELEASE_API    https://<host>/api/v1/repos/<owner>/<repo>
    RELEASE_TOKEN  access token for it

Uploads exactly what `SHA256SUMS.txt` lists, and `SHA256SUMS.txt` itself
(#353). It used to take a glob of the folder, which also picked up a file
that was never checksummed -- a package left from an earlier try, say.

The release is made as a draft and only released once every file is on
the server and read back with the checksum it was uploaded with (#353).
It used to be made public first and get its files afterwards, so a run
that stopped halfway left a public release with half its files, and
`--publish-only` then made a second one rather than finishing the first.
Now a run that stopped finds its draft again: files already there with
the right content stay, a wrong or unlisted one is replaced or removed,
and the draft is released at the end. A release that is already public is
never changed; if it lacks a file, that is for a person to look at.
"""

import hashlib
import json
import os
import sys
import urllib.parse
import urllib.request


def fail(message):
    raise SystemExit(f"FEHLER: {message}")


class Gitea:
    def __init__(self, api, token):
        self.api = api.rstrip("/")
        self.token = token

    def call(self, method, url, data=None, kind="application/json", raw=False):
        if not url.startswith(("http://", "https://")):
            url = self.api + url
        request = urllib.request.Request(url, data=data, method=method, headers={
            "Authorization": "token " + self.token, "Content-Type": kind,
            "Accept": "application/json"})
        with urllib.request.urlopen(request, timeout=900) as response:
            body = response.read()
            return body if raw else json.loads(body or b"null")

    def json(self, method, path, payload):
        return self.call(method, path, json.dumps(payload).encode())

    def release_for(self, tag):
        """The release of this tag, drafts included, or None. Listed rather
        than asked for by tag: that lookup has not always shown drafts."""
        page = 1
        while True:
            releases = self.call("GET", f"/releases?limit=50&page={page}")
            for release in releases:
                if release.get("tag_name") == tag:
                    return release
            if len(releases) < 50:
                return None
            page += 1

    def assets(self, release_id):
        return self.call("GET", f"/releases/{release_id}/assets") or []


def listed_files(out):
    """Name and SHA-256 of every file SHA256SUMS.txt lists, checked here."""
    sums = os.path.join(out, "SHA256SUMS.txt")
    if not os.path.isfile(sums):
        fail(f"{sums} fehlt")
    files = {}
    for line in open(sums, encoding="utf-8").read().splitlines():
        if not line.strip():
            continue
        digest, _, name = line.partition("  ")
        name = name.lstrip("*")
        if not name or "/" in name or len(digest) != 64:
            fail(f"SHA256SUMS.txt: Zeile nicht lesbar: {line!r}")
        path = os.path.join(out, name)
        if not os.path.isfile(path):
            fail(f"{name} steht in SHA256SUMS.txt, liegt aber nicht im Ordner")
        if sha256(open(path, "rb").read()) != digest:
            fail(f"{name}: Prüfsumme stimmt nicht")
        files[name] = digest
    if not files:
        fail("SHA256SUMS.txt ist leer")
    files["SHA256SUMS.txt"] = sha256(open(sums, "rb").read())
    return files


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def publish(gitea, out, version):
    tag = f"v{version}"
    files = listed_files(out)
    text = open(os.path.join(out, f"RELEASE-TEXT-v{version}.md"),
                encoding="utf-8").read()
    fields = {"tag_name": tag, "name": f"PreppSuite {version}", "body": text,
              "prerelease": False}

    release = gitea.release_for(tag)
    if release is not None and not release.get("draft"):
        present = {a["name"] for a in release.get("assets") or []}
        missing = sorted(set(files) - present)
        if missing:
            fail(f"{tag} ist schon veröffentlicht, aber ohne {', '.join(missing)}; "
                 "ein veröffentlichtes Release wird nicht verändert")
        print(f"{tag} ist schon veröffentlicht und vollständig: {release['html_url']}")
        return
    if release is None:
        release = gitea.json("POST", "/releases", {**fields, "draft": True})
        print(f"Entwurf angelegt: {release['html_url']}")
    else:
        # The text may have been corrected since the run that stopped.
        release = gitea.json("PATCH", f"/releases/{release['id']}",
                             {**fields, "draft": True})
        print(f"Entwurf fortgesetzt: {release['html_url']}")
    rid = release["id"]

    for asset in gitea.assets(rid):
        name = asset["name"]
        if name in files and sha256(gitea.call(
                "GET", asset["browser_download_url"], raw=True)) == files[name]:
            print(" ", name, "schon da")
            files[name] = None  # nothing more to do for it
            continue
        gitea.call("DELETE", f"/releases/{rid}/assets/{asset['id']}", raw=True)
        print(" ", name, "entfernt" if name not in files else "ersetzt")

    for name, digest in sorted(files.items()):
        if digest is None:
            continue
        data = open(os.path.join(out, name), "rb").read()
        asset = gitea.call("POST", f"/releases/{rid}/assets?name="
                           + urllib.parse.quote(name), data, "application/octet-stream")
        back = gitea.call("GET", asset["browser_download_url"], raw=True)
        same = sha256(back) == digest
        print(" ", name, "ok" if same else "ABWEICHUNG")
        if not same:
            fail(f"{name} kam anders zurück, als es hochgeladen wurde; "
                 "der Entwurf bleibt, --publish-only setzt ihn fort")

    # Read back once more: exactly the listed files, nothing besides.
    present = sorted(a["name"] for a in gitea.assets(rid))
    if present != sorted(files):
        fail(f"im Entwurf liegen {present}, erwartet {sorted(files)}")
    release = gitea.json("PATCH", f"/releases/{rid}", {**fields, "draft": False})
    if release.get("draft"):
        fail("der Entwurf ließ sich nicht veröffentlichen")
    print(release["html_url"])


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    api, token = os.environ.get("RELEASE_API"), os.environ.get("RELEASE_TOKEN")
    if not api or not token:
        fail("RELEASE_API und RELEASE_TOKEN setzen")
    publish(Gitea(api, token), sys.argv[1], sys.argv[2])


if __name__ == "__main__":
    main()
