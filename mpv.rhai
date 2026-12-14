const RECIPE_API = 1;
// mpv: a Recipe group, installed into the system root (`recipe --system install mpv`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a program the OS images did not ship before: its packages are the builds the
// base and desktop locks of each OS already hold, pinned by SHA-256.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: mpv.pins beside this file (the pinned packages and
// the group's version), written by `cargo xtask base groups acorn` (musl:
// Alpine APKs) from the seeds below. A package more than one group needs
// belongs to desktop-libs.
//
// What was checked 2026-12-13 against Alpine v3.25 community APKINDEX and our
// own download of mpv-0.42.0-r0.apk: the base `mpv` package itself ships the
// menu entry usr/share/applications/mpv.desktop, the icons and the metainfo
// file. No subpackage is needed for them: mpv-lua-scripts holds only example
// Lua scripts, mpv-libs only libmpv.so for other programs, and mpv-mpris only
// the MPRIS plugin. The on-screen controls are built into the program (the
// binary's strings name the osc/visibility script bindings), so no extra
// package is needed for them either. The package's .PKGINFO depends list names
// no yt-dlp: network streams play without it, and it is not pulled in.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl-cdn.alpinelinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "app",
    category: "media",
    libc: ["musl"],
    systems: ["acornos"],
    details: "mpv, a video player. The menu entry, icons and on-screen controls come with the base package; yt-dlp is not installed with it.",
    homepage: "https://mpv.io/",
    license: "GPL-2.0-or-later",
    adds: #{ programs: ["mpv"], menu: ["mpv Media Player"] },
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "mpv", description: "mpv video player" };   // version: mpv.pins

// What this group installs, by name; the generator adds what they need.
// musl: AcornOS (Alpine v3.25). LevitateOS (glibc) gets no mpv recipe.
const PACKAGES = #{
    musl: ["mpv"],
};

let deps = ["desktop-libs"];
