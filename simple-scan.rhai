const RECIPE_API = 1;
// simple-scan: a Recipe group, installed into the system root (`recipe --system install simple-scan`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a share of the packages the OS images shipped burned in until now: the same
// builds, pinned to the base and desktop locks of each OS.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: simple-scan.pins beside this file (the pinned packages and
// the group's version), written by `cargo xtask base groups levitate` (glibc:
// Fedora RPMs) and `cargo xtask base groups acorn` (musl: Alpine APKs) from the
// seeds below. A package more than one group needs belongs to desktop-libs.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "app",
    category: "graphics",
    libc: ["musl"],
    systems: ["acornos"],
    details: "Document Scanner scans images and documents over SANE and its drivers, which this group brings.",
    homepage: "https://gitlab.gnome.org/GNOME/simple-scan",
    license: "GPL-3.0-or-later",
    adds: #{ programs: ["simple-scan"], menu: ["Document Scanner"] },
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "simple-scan", description: "A scanning program, with the scanner drivers" };   // version: simple-scan.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine 3.25).
// sane-airscan: driverless network scanners (eSCL, and WSD where the
// firewall lets the answers in: UDP from port 3702).
const PACKAGES = #{
    musl:  ["simple-scan", "sane-backends", "sane-airscan"],
};

// Accounts the packages' files or daemons need that their own
// usr/lib/sysusers.d does not make (sysusers.d `g`/`u` lines). Fedora packages
// ship sysusers.d files; Alpine packages make theirs in install scripts, which
// never run, so the AcornOS lines are written here from those scripts.
const ACCOUNTS = #{ musl: ["g scanner -", "u saned - 'SANE network scanning daemon' /run/saned /sbin/nologin", "m saned scanner"] };

let deps = ["desktop-libs"];

// Same as skanlite.rhai: stop the Epson driver from searching the network on
// every scan start. One with a network scanner names it in this file.
fn configure(tree) {
    let file = "etc/sane.d/epsonds.conf";
    if !exists(join_path(tree, file)) { return; }
    let text = "";
    for line in tree_text(tree, file).split("\n") {
        if trim(line) == "net autodiscovery" { line = "#net autodiscovery"; }
        text += line + "\n";
    }
    put(tree, file, text.sub_string(0, text.len() - 1), 0o644);
}
