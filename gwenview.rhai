const RECIPE_API = 1;
// gwenview: a Recipe group, installed into the system root (`recipe --system install gwenview`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a program the OS images did not ship before: its packages are the builds the
// base and desktop locks of each OS already hold, pinned by SHA-256.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: gwenview.pins beside this file (the pinned packages and
// the group's version), written by `cargo xtask base groups levitate` (glibc:
// Fedora RPMs) from the seeds below. A package more than one group needs
// belongs to desktop-libs.
//
// What was checked 2026-12-13 against Fedora 45 updates metadata and our own
// download of gwenview-26.12.0-1.fc45.x86_64.rpm: the package ships
// /usr/bin/gwenview and /usr/bin/gwenview_importer, the menu entries
// usr/share/applications/org.kde.gwenview.desktop and
// org.kde.gwenview_importer.desktop (the viewer's MimeType lists image types
// and directories), icons and licences. The generator pulls gwenview-libs for
// the libgwenviewlib.so.5 the program links.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "app",
    category: "graphics",
    libc: ["glibc"],
    systems: ["levitateos", "bloodloss"],
    details: "Gwenview, KDE's image viewer.",
    homepage: "https://apps.kde.org/gwenview/",
    license: "GPL-2.0-or-later AND IJG AND LGPL-2.1-or-later AND MIT AND (GPL-2.0-only OR GPL-3.0-only)",
    adds: #{ programs: ["gwenview", "gwenview_importer"], menu: ["Gwenview"] },
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "gwenview", description: "KDE's image viewer" };   // version: gwenview.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). AcornOS (musl) gets no Gwenview recipe.
const PACKAGES = #{
    glibc: ["gwenview"],
};

let deps = ["desktop-libs"];
