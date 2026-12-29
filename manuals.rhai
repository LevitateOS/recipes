const RECIPE_API = 1;
// manuals: a Recipe group, installed into the system root (`recipe --system install manuals`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a share of the packages the OS images shipped burned in until now: the same
// builds, pinned to the base and desktop locks of each OS.
//
// Hand-written: ABOUT, the seeds per C library and per OS, the accounts and
// the groups it needs (deps). Generated: manuals.pins beside this file (the
// pinned packages and the group's version), written by
// `cargo xtask base groups levitate` (glibc: Fedora RPMs),
// `cargo xtask base groups acorn` (musl: Alpine APKs) and
// `cargo xtask base groups ember` (emberos: Rocky Linux RPMs) from the seeds
// below. A package more than one group needs belongs to desktop-libs.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443", "dl.rockylinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "acornos", "emberos", "bloodloss"],
    details: "The man command (man-db on LevitateOS and EmberOS, mandoc with the Linux man-pages on AcornOS).",
    homepage: "https://man-db.gitlab.io/man-db/",
    license: "GPL-2.0-or-later AND BSD-3-Clause",
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "manuals", description: "Manual pages" };   // version: manuals.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine 3.25). emberos:
// EmberOS (Rocky Linux 10, same man-db stack as LevitateOS, declared
// explicitly so a future glibc-seed change cannot silently move Ember).
const PACKAGES = #{
    glibc: ["man-db"],
    musl:  ["mandoc", "mandoc-apropos", "man-pages"],
    emberos: ["man-db"],
};

let deps = [];

fn configure(tree) {
    if PACKAGE_FORMAT != "rpm" { return; }
    for pair in [["usr/bin/man", "man.man-db"], ["usr/bin/apropos", "apropos.man-db"], ["usr/bin/whatis", "whatis.man-db"],
                 ["usr/share/man/man1/man.1.gz", "man.man-db.1.gz"], ["usr/share/man/man1/apropos.1.gz", "apropos.man-db.1.gz"],
                 ["usr/share/man/man1/whatis.1.gz", "whatis.man-db.1.gz"],
                 ["usr/bin/soelim", "soelim.groff"], ["usr/share/man/man1/soelim.1.gz", "soelim.groff.1.gz"]] {
        if !exists(join_path(tree, dirname(pair[0]) + "/" + pair[1])) { throw "manuals: the packages no longer ship /" + dirname(pair[0]) + "/" + pair[1]; }
        put_link(tree, pair[0], pair[1]);
    }
    // `apropos` and `man -k` search a database that Fedora's file trigger
    // refreshes by starting man-db-cache-update.service. No trigger runs here,
    // so a timer starts that service once after each boot, when the computer
    // has settled; with nothing new it takes a moment.
    tree_text(tree, "usr/lib/systemd/system/man-db-cache-update.service");
    put(tree, "usr/lib/systemd/system/man-db-cache-update.timer",
        "[Unit]\nDescription=Refresh the manual pages' search database\n\n[Timer]\nOnBootSec=10min\n\n[Install]\nWantedBy=timers.target\n", 0o644);
    put_link(tree, "etc/systemd/system/timers.target.wants/man-db-cache-update.timer", "/usr/lib/systemd/system/man-db-cache-update.timer");
}
