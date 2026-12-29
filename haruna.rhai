const RECIPE_API = 1;
// haruna: a Recipe group, installed into the system root (`recipe --system install haruna`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a program the OS images did not ship before: its packages are the builds the
// base and desktop locks of each OS already hold, pinned by SHA-256.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: haruna.pins beside this file (the pinned packages and
// the group's version), written by `cargo xtask base groups levitate` (glibc:
// Fedora RPMs) from the seeds below. A package more than one group needs
// belongs to desktop-libs.
//
// What was checked 2026-12-13 against Fedora 45 updates metadata and our own
// download of haruna-1.9.0-2.fc45.x86_64.rpm: the package ships /usr/bin/haruna,
// the menu entry usr/share/applications/org.kde.haruna.desktop (MimeType lists
// video and audio types), icons and licences. It links libavcodec.so.63,
// libavformat.so.63, libavutil.so.61, libavfilter.so.12 and libswscale.so.10,
// so H.264/HEVC files need the full FFmpeg library from the `codecs` recipe:
// the desktop libraries carry Fedora's cut-down libavcodec-free, which leaves
// those formats out.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "app",
    category: "media",
    libc: ["glibc"],
    systems: ["levitateos", "bloodloss"],
    details: "Haruna, a Qt/QML video player built on libmpv. H.264/HEVC files need the `codecs` recipe: this uses the system's FFmpeg, whose cut-down build leaves those formats out.",
    homepage: "https://invent.kde.org/multimedia/haruna/",
    license: "BSD-3-Clause AND CC-BY-4.0 AND CC-BY-SA-4.0 AND GPL-2.0-or-later AND GPL-3.0-or-later AND MIT",
    adds: #{ programs: ["haruna"], menu: ["Haruna"] },
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "haruna", description: "Haruna video player" };   // version: haruna.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). AcornOS (musl) gets no Haruna recipe.
const PACKAGES = #{
    glibc: ["haruna"],
};

let deps = ["desktop-libs"];
