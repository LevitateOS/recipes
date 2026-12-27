#!/usr/bin/python3 -I
"""Pin the Fedora package set of the `desktop-runtime` Recipe library recipe.

The approach of `cargo xtask base lock` (LevitateOS xtask/src/tasks/base.rs),
narrowed to what a carried runtime needs:

- read the seeds from the recipe's `PACKAGES` declaration (a plain list,
  docs/recipe-format.md of LevitateOS/recipe, section 2.6);
- read the Fedora RELEASE release and updates repositories' primary index
  (checked against repomd.xml), newest build of each x86_64/noarch name;
- resolve the closure of the seeds following only *shared-library* requires
  (`libfoo.so.N()(64bit)` and its versioned forms), so the set is every
  package that ships a library something in the set links against, and no
  package that only a program, daemon, scriptlet or data dependency pulls in;
  providers are chosen by the same rule as base.rs;
- download each RPM once into the cache, check it against the index
  SHA-256 and the release signing key (rpmkeys --checksig, against a
  throwaway rpmdb in a temporary directory);
- write the pins file `desktop-runtime.pins` beside the recipe (section 2.7).
  The recipe's own text is never touched.

Regenerate (network; a few minutes, ~70 MB):

    python3 -I generators/desktop-runtime-pins.py

`--check` only reports what would change (network, no download, no write):
it exits 1 when the rendered file, header included, differs from the file on
disk.

The script writes nothing inside the checkout except the pins file. The
downloaded RPMs go to `$XDG_CACHE_HOME/levitate-pins/rpms` (or
`~/.cache/levitate-pins/rpms`); `--cache DIR` picks another directory. The
Fedora 45 public key is vendored as `generators/keys/RPM-GPG-KEY-fedora-45-primary`
(fingerprint 4F50 A611 4CD5 C697 6A7F 1179 655A 4B02 F577 861E); `--key PATH`
uses another key file.
"""

import argparse
import datetime
import hashlib
import io
import os
import re
import subprocess
import sys
import tempfile
import urllib.request
import xml.etree.ElementTree as ET

RELEASE = 45
MIRROR = "https://dl.fedoraproject.org/pub/fedora/linux"
REPOS = [
    f"{MIRROR}/releases/{RELEASE}/Everything/x86_64/os/",
    f"{MIRROR}/updates/{RELEASE}/Everything/x86_64/",
]
# Fedora deletes a superseded build from the updates repository, so those
# packages are pinned at koji, which keeps every build (same file, same
# checksum as the repository's). koji's plain file is the unsigned build; the
# signed one is under data/signed/<short key id>/. Same rule as pinned_url in
# LevitateOS xtask/src/tasks/base.rs. The key id is Fedora 45's.
KOJI = "https://kojipkgs.fedoraproject.org/packages"
KOJI_KEY = "f577861e"
HERE = os.path.dirname(os.path.abspath(__file__))
KEY = os.path.join(HERE, "keys", f"RPM-GPG-KEY-fedora-{RELEASE}-primary")
CACHE = os.path.join(
    os.environ.get("XDG_CACHE_HOME") or os.path.join(os.path.expanduser("~"), ".cache"),
    "levitate-pins",
    "rpms",
)

# The seeds are the recipe's PACKAGES (what Electron 3x/4x and Chrome declare,
# plus the libraries those load by name rather than link, and the packages that
# carry the runtime data). The names below are taken for some files only, and
# their requires are not followed: Fedora 45's gdk-pixbuf decodes through
# glycin, whose loaders are programs here; the recipe keeps glycin-image-rs and
# glycin-svg (libc/libgcc_s/librsvg2/cairo/GLib only) and not the HEIF and JPEG
# XL loaders that pull libheif and libjxl. The recipe's closure check proves
# what it keeps links only inside the set.
FILES_ONLY = ["glycin-loaders"]
RECIPE = os.path.join(os.path.dirname(HERE), "desktop-runtime.rhai")
PINS = os.path.join(os.path.dirname(HERE), "desktop-runtime.pins")


def read_seeds(path):
    """The names in the recipe's literal `const PACKAGES = [ ... ];` list."""
    text = open(path).read()
    m = re.search(r"^const PACKAGES = \[(.*?)^\];", text, re.S | re.M)
    if not m:
        sys.exit(f"{path} has no plain-list `const PACKAGES = [ ... ];`")
    code = "\n".join(line.split("//")[0] for line in m.group(1).splitlines())
    names = re.findall(r'"([^"]+)"', code)
    if not names:
        sys.exit(f"{path}: PACKAGES names no package")
    return names


SONAME = re.compile(r"^[^ ()]+\.so(\.[^ ()]*)?(\([^)]*\))?\(64bit\)$")


def fetch(url):
    with urllib.request.urlopen(url, timeout=120) as r:
        return r.read()


def rpmvercmp(a, b):
    # rpm's segment comparison, enough for Fedora's version strings.
    def segs(s):
        out, i = [], 0
        while i < len(s):
            c = s[i]
            if c == "~" or c == "^":
                out.append(c)
                i += 1
            elif c.isdigit():
                j = i
                while j < len(s) and s[j].isdigit():
                    j += 1
                out.append(int(s[i:j]))
                i = j
            elif c.isalpha():
                j = i
                while j < len(s) and s[j].isalpha():
                    j += 1
                out.append(s[i:j])
                i = j
            else:
                i += 1
        return out

    x, y = segs(a), segs(b)
    for p, q in zip(x, y):
        if p == q:
            continue
        if p == "~":
            return -1
        if q == "~":
            return 1
        if p == "^":
            return -1
        if q == "^":
            return 1
        if isinstance(p, int) and isinstance(q, int):
            return -1 if p < q else 1
        if isinstance(p, int):
            return 1
        if isinstance(q, int):
            return -1
        return -1 if p < q else 1
    if len(x) == len(y):
        return 0
    longer = x if len(x) > len(y) else y
    nxt = longer[min(len(x), len(y))]
    sign = 1 if len(x) > len(y) else -1
    if nxt == "~":
        return -sign
    return sign


def evr_cmp(a, b):
    ea, eb = int(a["epoch"] or 0), int(b["epoch"] or 0)
    if ea != eb:
        return -1 if ea < eb else 1
    return rpmvercmp(a["ver"], b["ver"]) or rpmvercmp(a["rel"], b["rel"])


def pinned_url(repo, href, sourcerpm, arch):
    mirror_url = repo + href
    if "/updates/" not in repo or not sourcerpm or not sourcerpm.endswith(".src.rpm"):
        return mirror_url
    # The source package's own name-version-release, not the binary's.
    source, sver, srel = sourcerpm[: -len(".src.rpm")].rsplit("-", 2)
    return f"{KOJI}/{source}/{sver}/{srel}/data/signed/{KOJI_KEY}/{arch}/{href.rsplit('/', 1)[1]}"


def primary(repo, newest):
    repomd = fetch(repo + "repodata/repomd.xml").decode()
    sect = next(s for s in repomd.split("<data ") if s.startswith('type="primary"'))
    href = re.search(r'<location href="([^"]+)"', sect).group(1)
    sha = re.search(r'<checksum type="sha256">([0-9a-f]+)</checksum>', sect).group(1)
    blob = fetch(repo + href)
    if hashlib.sha256(blob).hexdigest() != sha:
        sys.exit(f"{repo}{href} does not match repomd.xml")
    tool = {"zst": "zstd", "gz": "gzip", "xz": "xz"}[href.rsplit(".", 1)[1]]
    xml = subprocess.run([tool, "-dc"], input=blob, capture_output=True, check=True).stdout
    ns = {"c": "http://linux.duke.edu/metadata/common", "rpm": "http://linux.duke.edu/metadata/rpm"}
    for _, el in ET.iterparse(io.BytesIO(xml)):
        if el.tag != "{http://linux.duke.edu/metadata/common}package":
            continue
        arch = el.findtext("c:arch", namespaces=ns)
        if arch not in ("x86_64", "noarch"):
            el.clear()
            continue
        v = el.find("c:version", ns)
        fmt = el.find("c:format", ns)
        size = el.find("c:size", ns)
        p = {
            "name": el.findtext("c:name", namespaces=ns),
            "arch": arch,
            "epoch": v.get("epoch"), "ver": v.get("ver"), "rel": v.get("rel"),
            "sha256": el.find("c:checksum", ns).text,
            "url": pinned_url(
                repo,
                el.find("c:location", ns).get("href"),
                fmt.findtext("rpm:sourcerpm", namespaces=ns),
                arch,
            ),
            "size": int(size.get("package")),
            "installed": int(size.get("installed")),
            # The pins LICENCE column is the rest of the line, so inner runs of
            # whitespace become one space (as `cargo xtask base groups` writes it).
            "license": " ".join((fmt.findtext("rpm:license", namespaces=ns) or "").split()) or "-",
            "provides": [e.get("name") for e in fmt.findall("rpm:provides/rpm:entry", ns)]
            + [f.text for f in fmt.findall("c:file", ns)],
            "requires": [e.get("name") for e in fmt.findall("rpm:requires/rpm:entry", ns)],
        }
        assert el.find("c:checksum", ns).get("type") == "sha256"
        cur = newest.get(p["name"])
        if cur is None or evr_cmp(p, cur) > 0:
            newest[p["name"]] = p
        el.clear()


def resolve(pkgs, seeds):
    providers = {}
    for p in pkgs.values():
        for cap in p["provides"] + [p["name"]]:
            providers.setdefault(cap, [])
            if p["name"] not in providers[cap]:
                providers[cap].append(p["name"])
    missing = [s for s in seeds + FILES_ONLY if s not in pkgs]
    if missing:
        sys.exit("Fedora has no x86_64/noarch build of: " + ", ".join(missing))
    chosen, provided, todo, skipped = set(), set(), [], {}
    prefer = set(seeds)

    def install(n):
        if n not in chosen:
            chosen.add(n)
            provided.add(n)
            provided.update(pkgs[n]["provides"])
            todo.append(n)

    for s in seeds:
        install(s)
    for s in FILES_ONLY:
        chosen.add(s)
    unresolved = []
    while todo:
        n = todo.pop()
        for req in pkgs[n]["requires"]:
            if req.startswith("rpmlib(") or not SONAME.match(req):
                skipped.setdefault(n, []).append(req)
                continue
            if req in provided:
                continue
            cands = providers.get(req)
            if not cands:
                unresolved.append(f"{n} requires {req}")
                continue
            install(min(cands, key=lambda c: (c != req, c not in prefer, len(c), c)))
    if unresolved:
        sys.exit("unresolvable:\n  " + "\n  ".join(sorted(set(unresolved))))
    return chosen, skipped


def nevra(p):
    return f'{p["name"]}-{p["ver"]}-{p["rel"]}.{p["arch"]}'


def download_verified(rpms, cache):
    os.makedirs(cache, exist_ok=True)
    files = []
    for p in rpms:
        path = os.path.join(cache, p["url"].rsplit("/", 1)[1])
        def ok():
            if not os.path.isfile(path):
                return False
            h = hashlib.sha256()
            with open(path, "rb") as f:
                for chunk in iter(lambda: f.read(1 << 20), b""):
                    h.update(chunk)
            return h.hexdigest() == p["sha256"]
        if not ok():
            data = fetch(p["url"])
            if hashlib.sha256(data).hexdigest() != p["sha256"] or len(data) != p["size"]:
                sys.exit(f'{p["url"]} does not match its repository checksum/size')
            with open(path + ".part", "wb") as f:
                f.write(data)
            os.replace(path + ".part", path)
        files.append(path)
    return files


def check_signatures(files, key):
    if not os.path.isfile(key):
        sys.exit(f"the signing key {key} does not exist; pass the Fedora {RELEASE} primary key file with --key PATH")
    with tempfile.TemporaryDirectory(prefix="levitate-pins-rpmdb-") as db:
        subprocess.run(["rpmkeys", "--dbpath", db, "--import", key], check=True)
        out = subprocess.run(["rpmkeys", "--dbpath", db, "--checksig", *files], capture_output=True, text=True)
    bad = [l for l in out.stdout.splitlines() if not l.endswith("signatures OK")]
    if out.returncode or bad or len(out.stdout.splitlines()) != len(files):
        sys.exit("signature check failed:\n" + "\n".join(bad) + out.stderr)
    print(f"[ok] {len(files)} RPMs signed by the Fedora {RELEASE} key", file=sys.stderr)


def render(rpms, today):
    lines = [
        "# desktop-runtime.pins: written by `recipes/generators/desktop-runtime-pins.py`; do not edit.",
        f"# Fedora {RELEASE} release and updates, generated {today}: the seeds and every package whose shared library one of them links against.",
        f"version {RELEASE}.{today.strftime('%Y%m%d')}",
        "",
        "[any rpm]",
    ]
    for p in rpms:
        lines.append(f'{p["name"]} {p["sha256"]} {p["size"]} - {p["url"]} {p["license"]}')
    return "\n".join(lines) + "\n"


def pin_lines(text):
    """The package lines of a pins file (the date-bearing header is left out)."""
    return [l for l in text.splitlines() if l and not l.startswith(("#", "version ", "["))]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=PINS, help="the pins file to write (default: desktop-runtime.pins beside the recipe)")
    ap.add_argument("--check", action="store_true", help="report what would change and exit 1 if anything would; downloads and writes nothing")
    ap.add_argument("--key", default=KEY, help=f"the Fedora {RELEASE} primary public key file (default: {KEY})")
    ap.add_argument("--cache", default=CACHE, help=f"where downloaded RPMs are kept (default: {CACHE})")
    ap.add_argument("--skipped", action="store_true", help="list the requires not followed")
    a = ap.parse_args()
    seeds = [s for s in read_seeds(RECIPE) if s not in FILES_ONLY]
    newest = {}
    for repo in REPOS:
        print(f"[step] read {repo}", file=sys.stderr)
        primary(repo, newest)
    chosen, skipped = resolve(newest, seeds)
    rpms = [newest[n] for n in sorted(chosen)]
    if a.skipped:
        for n in sorted(skipped):
            print(n + ": " + ", ".join(sorted(set(skipped[n]))))
    print(f"{len(rpms)} packages, {sum(p['size'] for p in rpms)} bytes to download, "
          f"{sum(p['installed'] for p in rpms)} bytes installed", file=sys.stderr)
    text = render(rpms, datetime.date.today())
    old = open(a.out).read() if os.path.isfile(a.out) else ""
    old_lines, new_lines = set(pin_lines(old)), set(pin_lines(text))
    for x in sorted(old_lines - new_lines):
        print("  - " + x.split(" ")[0] + " " + x.split(" ")[4].rsplit("/", 1)[1])
    for x in sorted(new_lines - old_lines):
        print("  + " + x.split(" ")[0] + " " + x.split(" ")[4].rsplit("/", 1)[1])
    if old != text and old_lines == new_lines:
        print("  ~ header only", file=sys.stderr)
    if a.check:
        sys.exit(0 if old == text else 1)
    files = download_verified(rpms, a.cache)
    check_signatures(files, a.key)
    if old == text:
        print(f"{a.out} is current", file=sys.stderr)
        return
    open(a.out, "w").write(text)
    print(f"wrote {a.out}", file=sys.stderr)


if __name__ == "__main__":
    main()
