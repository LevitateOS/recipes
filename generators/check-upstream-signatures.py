#!/usr/bin/python3 -I
"""Check the hand-made pins of codecs, steam and antigravity against upstream.

These recipes pin files whose SHA-256 was taken from our own download. This
script downloads each pinned file again into a temporary directory, checks it
against the pin in the recipe, and then checks the signature chain upstream
publishes for it, with public keys vendored in `generators/keys/`:

- codecs, the four RPM Fusion free packages: `rpmkeys --checksig` against a
  throwaway rpmdb that holds only RPM Fusion's free key for Fedora 33 to 46
  (keys/RPM-GPG-KEY-rpmfusion-free-fedora-2020, key ID d651ff2e).
- codecs, Fedora's numactl-libs: the same with only the Fedora 45 primary key
  (keys/RPM-GPG-KEY-fedora-45-primary, key ID f577861e).
- steam, Valve's launcher tarball: `gpgv` checks dists/stable/InRelease of
  repo.steampowered.com/steam with Valve's archive keys (keys/valve-steam.gpg);
  the signed InRelease gives the SHA-256 of steam/source/Sources.gz, and that
  index lists the tarball with its SHA-256 and size, which must equal the pin.
- antigravity: Google publishes no checksum and no signature for the App
  tarball, and its signed apt and yum repositories carry only the older
  Antigravity IDE (checked 2026-12-07). Only the digest is checked: the pin is
  trust on first use, and the script says so.

Where the keys came from (2026-12-07):
- RPM-GPG-KEY-fedora-45-primary: the copy LevitateOS keeps for its Fedora
  locks; fingerprint 4F50 A611 4CD5 C697 6A7F 1179 655A 4B02 F577 861E, as
  published at https://fedoraproject.org/security/.
- RPM-GPG-KEY-rpmfusion-free-fedora-2020: from
  https://download1.rpmfusion.org/free/fedora/RPM-GPG-KEY-rpmfusion-free-fedora-2020;
  byte-identical to the copy attached to https://rpmfusion.org/keys and the
  one in github.com/rpmfusion/rpmfusion-free-release. Its fingerprint
  E9A4 91A3 DE24 7814 E7E0 67EA E06F 8ECD D651 FF2E is the one
  https://rpmfusion.org/keys lists for "RPM Fusion free for Fedora 33 ... 46".
- valve-steam.gpg: Valve's file
  https://repo.steampowered.com/steam/archive/stable/steam.gpg, unchanged. It
  holds Valve's two archive signing keys, BA18 16EF 8E75 005F CF5E 27A1 F24A
  EA9F B054 98B7 (2012) and DB23 C56B F0F3 77FD 0297 0A2A 8470 6F31 879D 59CB
  (2025); InRelease is signed by both.

Run it (network, about 220 MB downloaded into a temporary directory that is
removed afterwards; nothing in the checkout is written):

    python3 -I generators/check-upstream-signatures.py

`--only codecs,steam` checks only those recipes. `--corrupt RECIPE/SOURCE`
(e.g. `--corrupt steam/valve`) flips one byte of that file after it is
downloaded, to show that a damaged file fails. The script exits 1 and names
every file whose digest or signature check failed.
"""

import argparse
import gzip
import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
RECIPES = os.path.dirname(HERE)
KEYS = os.path.join(HERE, "keys")

RPMFUSION_FREE = ("RPM Fusion free (Fedora 2020) key d651ff2e", "RPM-GPG-KEY-rpmfusion-free-fedora-2020")
FEDORA_45 = ("Fedora 45 primary key f577861e", "RPM-GPG-KEY-fedora-45-primary")
VALVE = ("Valve's archive keys b05498b7 and 879d59cb", "valve-steam.gpg")
STEAM_REPO = "https://repo.steampowered.com/steam/dists/stable/"
STEAM_INDEX = "steam/source/Sources.gz"

# recipe, SOURCES entry, how its chain is checked, key.
TABLE = [
    ("codecs", "freeworld", "rpm", RPMFUSION_FREE),
    ("codecs", "x264", "rpm", RPMFUSION_FREE),
    ("codecs", "x265", "rpm", RPMFUSION_FREE),
    ("codecs", "vvenc", "rpm", RPMFUSION_FREE),
    ("codecs", "numactl", "rpm", FEDORA_45),
    ("firefox-codecs", "freeworld", "rpm", RPMFUSION_FREE),
    ("firefox-codecs", "x264", "rpm", RPMFUSION_FREE),
    ("firefox-codecs", "x265", "rpm", RPMFUSION_FREE),
    ("firefox-codecs", "vvenc", "rpm", RPMFUSION_FREE),
    ("firefox-codecs", "numactl", "rpm", FEDORA_45),
    ("steam", "valve", "apt-source", VALVE),
    ("antigravity", "release", "none", None),
]


def pins(recipe):
    """{source name: (url, sha256)} from the recipe's SOURCES map."""
    path = os.path.join(RECIPES, recipe + ".rhai")
    text = open(path).read()
    found = {}
    for m in re.finditer(r'(\w+): #\{\s*url: "([^"]+)",\s*sha256: "([0-9a-f]{64})"', text):
        found[m.group(1)] = (m.group(2), m.group(3))
    if not found:
        sys.exit(f"{path}: no SOURCES entry with url and sha256 found")
    return found


def download(url, path):
    with urllib.request.urlopen(url, timeout=120) as r, open(path, "wb") as f:
        shutil.copyfileobj(r, f, 1 << 20)


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def flip_byte(path):
    with open(path, "r+b") as f:
        f.seek(os.path.getsize(path) // 2)
        b = f.read(1)
        f.seek(-1, os.SEEK_CUR)
        f.write(bytes([b[0] ^ 0xFF]))


def check_rpm(path, key, tmp):
    """None when the package's signature is good and made by `key`, else the reason."""
    name, keyfile = key
    with tempfile.TemporaryDirectory(prefix="rpmdb-", dir=tmp) as db:
        imp = subprocess.run(["rpmkeys", "--dbpath", db, "--import", os.path.join(KEYS, keyfile)],
                             capture_output=True, text=True)
        if imp.returncode:
            return f"rpmkeys could not import {keyfile}: {imp.stderr.strip()}"
        out = subprocess.run(["rpmkeys", "--dbpath", db, "--checksig", path], capture_output=True, text=True)
    line = out.stdout.strip()
    # A good signed package ends "digests signatures OK"; an unsigned one says
    # only "digests OK", which is not enough.
    if out.returncode or not line.endswith("signatures OK"):
        return f"rpmkeys --checksig with only {name}: {line or out.stderr.strip()}"
    return None


def check_apt_source(path, url, pin, key, tmp):
    """None when Valve's signed InRelease, through Sources.gz, names this file with the pin, else the reason."""
    name, keyfile = key
    inrelease = os.path.join(tmp, "InRelease")
    signed = os.path.join(tmp, "InRelease.signed")
    download(STEAM_REPO + "InRelease", inrelease)
    home = tempfile.mkdtemp(prefix="gnupg-", dir=tmp)
    v = subprocess.run(["gpgv", "--homedir", home, "--keyring", os.path.join(KEYS, keyfile),
                        "--status-fd", "1", "--output", signed, inrelease],
                       capture_output=True, text=True)
    good = [l.split()[2] for l in v.stdout.splitlines() if l.startswith("[GNUPG:] VALIDSIG ")]
    if v.returncode or not good:
        return f"gpgv rejected {STEAM_REPO}InRelease with {name}: {v.stderr.strip()}"
    print(f"  InRelease signed by {', '.join(good)}", file=sys.stderr)
    # Only the text gpgv wrote out is trusted, never the file as downloaded.
    release = open(signed).read()
    m = re.search(r"^SHA256:\n((?: .*\n)+)", release, re.M)
    if not m:
        return "the signed InRelease has no SHA256 list"
    index_sha = None
    for row in m.group(1).splitlines():
        digest, size, name_ = row.split()
        if name_ == STEAM_INDEX:
            index_sha, index_size = digest, int(size)
    if not index_sha:
        return f"the signed InRelease does not list {STEAM_INDEX}"
    index = os.path.join(tmp, "Sources.gz")
    download(STEAM_REPO + STEAM_INDEX, index)
    if sha256(index) != index_sha or os.path.getsize(index) != index_size:
        return f"{STEAM_REPO}{STEAM_INDEX} does not match the SHA-256 and size in the signed InRelease"
    sources = gzip.decompress(open(index, "rb").read()).decode()
    file = url.rsplit("/", 1)[1]
    listed = re.findall(r"^ ([0-9a-f]{64}) (\d+) " + re.escape(file) + "$", sources, re.M)
    if not listed:
        return (f"{STEAM_INDEX} no longer lists {file}: Valve has moved on to a newer launcher. "
                "Pin the version Sources.gz lists (its URL, SHA-256 and size) and run this script again.")
    if (pin, os.path.getsize(path)) not in [(d, int(s)) for d, s in listed]:
        return f"{STEAM_INDEX} lists {file} as {listed}, not the pin {pin} with the downloaded size {os.path.getsize(path)}"
    return None


def main():
    ap = argparse.ArgumentParser(description="Check the upstream signature chains of the codecs, steam and antigravity pins.")
    ap.add_argument("--only", help="comma-separated recipe names to check (default: all of " +
                    ", ".join(sorted({r for r, *_ in TABLE})) + ")")
    ap.add_argument("--corrupt", action="append", default=[], metavar="RECIPE/SOURCE",
                    help="flip one byte of this file after downloading it, to show a damaged file fails")
    a = ap.parse_args()
    only = set(a.only.split(",")) if a.only else None
    known = {f"{r}/{s}" for r, s, *_ in TABLE}
    for c in a.corrupt:
        if c not in known:
            sys.exit(f"--corrupt {c}: no such file; the names are " + ", ".join(sorted(known)))
    if only and not only <= {r for r, *_ in TABLE}:
        sys.exit("--only names a recipe this script does not check: " + ", ".join(sorted(only - {r for r, *_ in TABLE})))
    failed = []
    with tempfile.TemporaryDirectory(prefix="upstream-signatures-") as tmp:
        for recipe, source, kind, key in TABLE:
            if only and recipe not in only:
                continue
            label = f"{recipe}/{source}"
            url, pin = pins(recipe)[source]
            work = tempfile.mkdtemp(prefix=f"{recipe}-{source}-", dir=tmp)
            path = os.path.join(work, url.rsplit("/", 1)[1])
            print(f"[step] {label}: download {url}", file=sys.stderr)
            try:
                download(url, path)
            except OSError as e:
                failed.append(f"{label}: download of {url} failed: {e}")
                continue
            if label in a.corrupt:
                flip_byte(path)
                print(f"  flipped one byte of {os.path.basename(path)} (--corrupt)", file=sys.stderr)
            got = sha256(path)
            if got != pin:
                failed.append(f"{label}: {url} has SHA-256 {got}, the pin in {recipe}.rhai is {pin}")
            try:
                if kind == "rpm":
                    why = check_rpm(path, key, work)
                elif kind == "apt-source":
                    why = check_apt_source(path, url, pin, key, work)
                else:
                    why = None
            except OSError as e:
                why = f"the signature chain could not be fetched: {e}"
            if why:
                failed.append(f"{label}: {why}")
            elif got == pin:
                if key:
                    print(f"[ok] {label}: SHA-256 matches the pin, signature checked with {key[0]}", file=sys.stderr)
                else:
                    print(f"[ok] {label}: SHA-256 matches the pin; upstream publishes no checksum or signature, "
                          "so the pin stays trust on first use", file=sys.stderr)
            shutil.rmtree(work)
    if failed:
        print("[fail] " + "\n[fail] ".join(failed), file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
