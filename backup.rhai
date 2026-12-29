const RECIPE_API = 1;
// backup: restic, the backup program LevitateOS, EmberOS and AcornOS ship in
// their default sets (or install with `recipe --system install backup`).
// (production-readiness design 27, phase 1: the engine, D1, and its delivery,
// D2). Installed into the system root (`recipe --system install backup`) with
// a receipt, so it can be removed like any other recipe. `rec-apps` depends on
// it, so every desktop installs it; base systems install it with the command
// above, on installed 1.0 systems too. What it does not ship is the `recbackup`
// wrapper of the design (phase 1): there is no recbackup program or prebuilt
// yet, so nothing here references it, and the recipe carries no schedule,
// autostart file, timer or periodic script.
//
// Why distro packages and not the upstream release: restic's own Linux asset
// is one bare bzip2 file (`restic_0.20.0_linux_amd64.bz2`), which Recipe
// cannot unpack (SOURCES formats are tar.gz, tar.xz, tar.bz2, tar.zst, zip
// and rpm; a bare .bz2 stays one compressed file). Fedora's and Alpine's own
// restic packages are the same Go program, built for each OS's own C library,
// from frozen release trees that never move. Checked 2026-12-09:
// - LevitateOS and EmberOS (glibc): Fedora 45's restic-0.19.1-1.fc45.x86_64.rpm,
//   from the frozen releases/45 tree. Its binary needs only libc and libresolv
//   (GLIBC_2.34 at most), which both bases ship, including Rocky Linux 10.3's
//   glibc 2.39. The package also carries the man pages, shell completions and
//   the licence texts, which this recipe keeps whole.
// - AcornOS (musl): Alpine 3.25's restic-0.20.0-r0.apk (AcornOS is on Alpine
//   3.25), linked against musl. Checked 2026-12-14: the package is signed by
//   the Alpine release key AcornOS trusts (distro/variants/acorn/keys), and
//   the signed community index lists it as the only, current restic build.
//   The package holds only the program; the licence text comes from restic's
//   own v0.20.0 tag (byte-identical to the v0.18.1 and v0.19.1 texts, same
//   BSD-2-Clause). There are no man pages on AcornOS; `restic --help` and the
//   generated docs stay correct where the packaged pages would name the other
//   version.
// The two builds write the same restic repository format (0.19.1 and 0.20.0
// both write format 2), so a disk written on one OS reads on the other; when
// either distro's tree moves, pin the matching build here (version, URL and
// SHA-256 together).
//
// No UPSTREAM and no latest(): the version is not free to move. Each side
// follows its distro's frozen tree, and the recipe moves only by hand.
//
// Hand-written: all of it. No pins file (it is not a group).
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443", "raw.githubusercontent.com:443"],
    // The larger package (Alpine, 17333012 bytes), rounded up.
    network_max_bytes: 18874368,
    // The unpacked Fedora package holds some 250 files (man pages and the
    // vendor licence tree).
    storage_max_objects: 4096,
    timeout_secs: 600,
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "emberos", "acornos", "bloodloss"],
    details: "restic, the backup program: versioned, deduplicated snapshots of your files, encrypted with a password you choose, kept on a USB disk, in another folder, on an SFTP server, or in cloud storage through rclone. A deleted or changed file is still in the earlier snapshots. The docs' backup page shows the setup, the daily command and how to read a disk back after a reinstall.",
    homepage: "https://restic.net",
    license: "BSD-2-Clause",
    adds: #{ programs: ["restic"], menu: [] },
    steps: #{
        download: "Downloads the pinned restic package (Fedora's RPM on LevitateOS and EmberOS, Alpine's APK on AcornOS) and the licence text, and checks every SHA-256.",
        build: "On AcornOS, unpacks Alpine's package and keeps the restic program. On LevitateOS and EmberOS the package is kept whole, with its man pages, completions and licences.",
        install: "Writes restic into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "backup", version: "2026.12.14", description: "Versioned, encrypted file backups with restic" };

let deps = [];

// One package per C library, fetched only there. The Fedora RPM unpacks
// natively; the Alpine APK is unpacked in build.
const SOURCES = #{
    glibc: #{
        url: "https://dl.fedoraproject.org/pub/fedora/linux/releases/45/Everything/x86_64/os/Packages/r/restic-0.19.1-1.fc45.x86_64.rpm",
        sha256: "b229a48631631311f0e17471ff088e6a81aab3d5b8070b327af20ab0611fd447",
        format: "rpm",
        strip: false,
        libc: "glibc",
    },
    musl: #{
        url: "https://dl-cdn.alpinelinux.org/alpine/v3.25/community/x86_64/restic-0.20.0-r0.apk",
        sha256: "760fade14033413f826ddeb73bade7f98ca4956c2111f2d054f60bc58ea73a2e",
        libc: "musl",
    },
    // Alpine's package carries no licence text; Fedora's carries its own, so
    // this fills the musl side only.
    licence: #{
        url: "https://raw.githubusercontent.com/restic/restic/v0.20.0/LICENSE",
        sha256: "6f08a01a9fab5b24e139a09f15cc24a73087c7bc09e3bacf099fdf2d767bf897",
        libc: "musl",
    },
};

// The Fedora package whole, at its own paths; the entries of the other C
// library's sources are left out with them. The musl program is placed in
// build, with the licence beside it.
const FILES = [
    ["glibc/", ""],
    ["licence", "usr/share/licenses/restic/LICENSE"],
];

fn build(src, out) {
    if HOST_LIBC != "musl" { return; }
    let unpacked = join_path(WORK, "apk");
    mkdir(unpacked);
    target_extract_apk(src.musl, unpacked);
    let bin = join_path(out, "usr/bin/restic");
    mkdir(dirname(bin));
    copy_file(join_path(unpacked, "usr/bin/restic"), bin);
    chmod(bin, 0o755);
}
