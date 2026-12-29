const RECIPE_API = 1;
// skanlite: a Recipe group, installed into the system root (`recipe --system install skanlite`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a share of the packages the OS images shipped burned in until now: the same
// builds, pinned to the base and desktop locks of each OS.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: skanlite.pins beside this file (the pinned packages and
// the group's version), written by `cargo xtask base groups levitate` (glibc:
// Fedora RPMs) and `cargo xtask base groups acorn` (musl: Alpine APKs) from the
// seeds below. A package more than one group needs belongs to desktop-libs.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "app",
    category: "graphics",
    libc: ["glibc"],
    systems: ["levitateos", "bloodloss"],
    details: "Skanlite scans images and documents, over SANE and its scanner drivers, which this group brings.",
    homepage: "https://apps.kde.org/skanlite/",
    license: "GPL-2.0-or-later",
    adds: #{ programs: ["skanlite"], menu: ["Skanlite"] },
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "skanlite", description: "KDE's scanning program, with the scanner drivers" };   // version: skanlite.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine 3.25).
const PACKAGES = #{
    glibc: ["skanlite", "sane-backends", "sane-backends-drivers-scanners"],
};

let deps = ["desktop-libs"];

// What sane-backends' install script does: the Epson driver does not search
// the network for scanners each time a scanning program starts. One with a
// network scanner names it (`net <address>`) in this file.
fn configure(tree) {
    let file = "etc/sane.d/epsonds.conf";
    let text = "";
    for line in tree_text(tree, file).split("\n") {
        if trim(line) == "net autodiscovery" { line = "#net autodiscovery"; }
        text += line + "\n";
    }
    put(tree, file, text.sub_string(0, text.len() - 1), 0o644);
}
