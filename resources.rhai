const RECIPE_API = 1;
// resources: a Recipe group, installed into the system root (`recipe --system install resources`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// AcornOS's system monitor with GPU use, because qps shows none. LevitateOS's
// System Monitor already shows GPU use, so this recipe stays AcornOS-only.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: resources.pins beside this file (the pinned packages and
// the group's version), written by `cargo xtask base groups acorn` (musl:
// Alpine APKs) from the seeds below. A package more than one group needs
// belongs to desktop-libs.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "app",
    category: "utilities",
    libc: ["musl"],
    systems: ["acornos"],
    details: "Resources shows CPU, memory, GPU, disk and network use, and ends processes.",
    homepage: "https://gitlab.gnome.org/GNOME/Incubator/resources",
    license: "GPL-2.0-or-later",
    adds: #{ programs: ["resources"], menu: ["Resources"] },
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "resources", description: "A system monitor" };   // version: resources.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine v3.25).
// The Alpine package needs no systemd: the program and its helpers link only
// the desktop libraries, and privileged process control goes through its
// polkit action, which polkit-elogind serves.
const PACKAGES = #{
    musl:  ["resources"],
};

let deps = ["desktop-libs"];
