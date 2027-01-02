const RECIPE_API = 1;
// rec-apps: LevitateOS's own desktop apps, Recipe (recipe-gui) and Recdirstat
// (disk-gui), installed into the system root (`recipe --system install
// rec-apps`) with a receipt. The prebuilt archives also hold two apps that
// are NOT installed here: the Recab app (recab-gui) and the Updater
// (updater-gui). Each is a package of its own, `recab-gui` and `updater-gui`
// (tools/gui/recab/, tools/gui/updater/), and the installer installs the one
// that fits the kind of installation, with its menu entry and icon. So FILES leaves
// out every file with "recab" or "updater" in its path, icons included. FILES
// does carry usr/share/licenses/desktop-apps (LICENSE-MIT, LICENSE-APACHE and
// NOTICE: the licence of all four apps and the notice that they use Qt under
// the LGPL-3.0). AcornOS also gets recsecret-ask, the window in which recsecret,
// its password store, asks for the password (tools/gui/secret/).
//
// The programs are the OS builder's pinned prebuilt tree (the
// LevitateOS/prebuilt release `desktop-apps-<key16>` that `prebuilt publish
// desktop-apps` makes from tools/gui/), compiled in each OS's own apps-build
// root against the Qt that desktop-libs ships: one archive per C library
// (SOURCES, by libc; Recipe fetches only this system's). The pins follow the
// newest published key (both builds are stripped and built without the story
// code; the musl one waits while AcornOS is on hold); when the apps or the Qt they
// are built against change, a new key is published and these pins must be moved
// to it (by hand today: nothing generates them).
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["github.com:443", "release-assets.githubusercontent.com:443", "objects.githubusercontent.com:443"],
    network_max_bytes: 8388608,
    timeout_secs: 1800,
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "acornos"],
    details: "Recipe, the software installer for recipes you can read or write, and Recdirstat, which shows where the space on the disk goes and how alike the two systems are. Built from LevitateOS's desktop-apps source for each OS's own Qt.",
    homepage: "https://github.com/LevitateOS/desktop-apps",
    license: "MIT OR Apache-2.0",
    steps: #{
        download: "Downloads the pinned prebuilt archive for this system's C library and checks its SHA-256.",
        install: "Unpacks it, keeps the two apps' programs, menu entries and icons, Recipe's polkit action, and the apps' licence and Qt notice (not the Recab app or the Updater, whose programs and policies come from the base; only their launchers and icons come from the installer), and writes them into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "rec-apps", version: "2026.12.30.3", description: "Recipe and Recdirstat, LevitateOS's desktop apps" };

let deps = ["desktop-libs", "backup"];

// The release asset per C library and the digest GitHub publishes for it.
// Their paths start at usr/, so the top folder is kept (strip: false).
const SOURCES = #{
    glibc: #{
        url: "https://github.com/LevitateOS/prebuilt/releases/download/desktop-apps-f9801de66adac65b/desktop-apps-levitate.tar.gz",
        sha256: "346485b638ac0721b55d627aab79a3f58f972a8b0cc9305e492a640261c0f627",
        strip: false,
        libc: "glibc",
    },
    musl: #{
        url: "https://github.com/LevitateOS/prebuilt/releases/download/desktop-apps-509b2ec2505b8095/desktop-apps-acorn.tar.gz",
        sha256: "05dbf617269524db1e065ba1cc5cdd5290429ca37855f0136b4c53755da82b1f",
        strip: false,
        libc: "musl",
    },
};

// What the system tree takes from the prebuilt tree of this system's C
// library; the entries of the other library's source are left out with it.
const FILES = [
    ["glibc/usr/bin/recipe-gui",                                    "usr/bin/recipe-gui", 0o755],
    ["glibc/usr/bin/disk-gui",                                      "usr/bin/disk-gui", 0o755],
    ["glibc/usr/share/applications/org.levitateos.recipe.desktop",  "usr/share/applications/org.levitateos.recipe.desktop", 0o644],
    ["glibc/usr/share/applications/org.levitateos.disk.desktop",    "usr/share/applications/org.levitateos.disk.desktop", 0o644],
    ["glibc/usr/share/polkit-1/actions/org.levitateos.recipe.policy", "usr/share/polkit-1/actions/org.levitateos.recipe.policy", 0o644],
    ["glibc/usr/share/icons/hicolor/scalable/apps/org.levitateos.recipe.svg", "usr/share/icons/hicolor/scalable/apps/org.levitateos.recipe.svg", 0o644],
    ["glibc/usr/share/icons/hicolor/scalable/apps/org.levitateos.disk.svg",   "usr/share/icons/hicolor/scalable/apps/org.levitateos.disk.svg", 0o644],
    ["glibc/usr/share/licenses/desktop-apps/LICENSE-MIT",           "usr/share/licenses/desktop-apps/LICENSE-MIT", 0o644],
    ["glibc/usr/share/licenses/desktop-apps/LICENSE-APACHE",        "usr/share/licenses/desktop-apps/LICENSE-APACHE", 0o644],
    ["glibc/usr/share/licenses/desktop-apps/NOTICE",                "usr/share/licenses/desktop-apps/NOTICE", 0o644],
    ["musl/usr/bin/recipe-gui",                                     "usr/bin/recipe-gui", 0o755],
    ["musl/usr/bin/disk-gui",                                       "usr/bin/disk-gui", 0o755],
    ["musl/usr/bin/recsecret-ask",                                  "usr/bin/recsecret-ask", 0o755],
    ["musl/usr/share/applications/org.levitateos.recipe.desktop",   "usr/share/applications/org.levitateos.recipe.desktop", 0o644],
    ["musl/usr/share/applications/org.levitateos.disk.desktop",     "usr/share/applications/org.levitateos.disk.desktop", 0o644],
    ["musl/usr/share/polkit-1/actions/org.levitateos.recipe.policy", "usr/share/polkit-1/actions/org.levitateos.recipe.policy", 0o644],
    ["musl/usr/share/icons/hicolor/scalable/apps/org.levitateos.recipe.svg", "usr/share/icons/hicolor/scalable/apps/org.levitateos.recipe.svg", 0o644],
    ["musl/usr/share/icons/hicolor/scalable/apps/org.levitateos.disk.svg",   "usr/share/icons/hicolor/scalable/apps/org.levitateos.disk.svg", 0o644],
    ["musl/usr/share/licenses/desktop-apps/LICENSE-MIT",            "usr/share/licenses/desktop-apps/LICENSE-MIT", 0o644],
    ["musl/usr/share/licenses/desktop-apps/LICENSE-APACHE",         "usr/share/licenses/desktop-apps/LICENSE-APACHE", 0o644],
    ["musl/usr/share/licenses/desktop-apps/NOTICE",                 "usr/share/licenses/desktop-apps/NOTICE", 0o644],
];
