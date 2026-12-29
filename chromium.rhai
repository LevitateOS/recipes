const RECIPE_API = 1;
// chromium: a Recipe group, installed into the system root (`recipe --system install chromium`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a program the OS images did not ship before: its packages are the builds the
// base and desktop locks of each OS already hold, pinned by SHA-256.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: chromium.pins beside this file (the pinned packages and
// the group's version), written by `cargo xtask base groups levitate` (glibc:
// Fedora RPMs) and `cargo xtask base groups acorn` (musl: Alpine APKs) from the
// seeds below. A package more than one group needs belongs to desktop-libs.
//
// What was checked 2026-12-13: Fedora 45 updates (chromium-158.0.8127.107-2)
// ships /usr/bin/chromium-browser (a link to the launcher script),
// usr/lib64/chromium-browser with the program, its pak files and the
// chrome-sandbox helper (0755 in the package, user namespaces), the menu entry
// usr/share/applications/chromium-browser.desktop, icons and licences. Alpine
// v3.25 community (chromium-158.0.8127.107-r0) ships /usr/bin/chromium and
// /usr/bin/chromium-browser, usr/lib/chromium with the program and the
// chrome-sandbox helper, the menu entry usr/share/applications/chromium.desktop,
// icons and metainfo. Neither ships Widevine: no libwidevinecdm.so is in
// either package's file list, so Netflix and the Spotify web player, which
// need Widevine, do not play in it. Google Chrome (the `chrome` recipe) carries
// Widevine; that is the difference.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "app",
    category: "web",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "acornos", "bloodloss"],
    details: "Chromium, the open-source web browser, as the distribution builds it: Fedora's build on LevitateOS, Alpine's on AcornOS. It ships no Widevine, so Netflix and the Spotify web player do not play in it; Google Chrome (the chrome recipe) is the build that carries Widevine.",
    homepage: "https://www.chromium.org/Home",
    license: "BSD-3-Clause AND LGPL-2.1-or-later AND Apache-2.0 AND IJG AND MIT AND GPL-2.0-or-later AND ISC AND OpenSSL AND (MPL-1.1 OR GPL-2.0-only OR LGPL-2.0-only)",
    adds: #{ programs: ["chromium-browser", "chromium"], menu: ["Chromium Web Browser"] },
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "chromium", description: "The Chromium web browser" };   // version: chromium.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine v3.25).
const PACKAGES = #{
    glibc: ["chromium"],
    musl:  ["chromium"],
};

let deps = ["desktop-libs", "graphics-drivers"];
