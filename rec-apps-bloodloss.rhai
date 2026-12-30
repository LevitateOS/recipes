const RECIPE_API = 1;
// rec-apps-bloodloss: BLOODLOSS's own desktop apps, Recipe (recipe-gui) and
// Recdirstat (disk-gui), installed into the system root (`recipe --system
// install rec-apps-bloodloss`) with a receipt. The prebuilt archive also holds
// two apps that are NOT installed here: the Recab app (recab-gui) and the
// Updater (updater-gui). Each is a package of its own, `recab-gui` and
// `updater-gui`, and the installer installs the one that fits the kind of
// installation, with its menu entry and icon. So FILES leaves out every file
// with "recab" or "updater" in its path, icons included. FILES does carry
// usr/share/licenses/desktop-apps (LICENSE-MIT, LICENSE-APACHE and NOTICE: the
// licence of all four apps and the notice that they use Qt under the
// LGPL-3.0).
//
// The programs are the OS builder's pinned prebuilt tree (the
// LevitateOS/prebuilt release `desktop-apps-<key16>` that `prebuilt publish
// desktop-apps bloodloss` makes from tools/gui/ with LEVITATE_BLOODLOSS=ON),
// compiled in BLOODLOSS's own apps-build root against the Qt that desktop-libs
// ships. The BLOODLOSS archive holds the BLOODLOSS look, and the LevitateOS
// and AcornOS archives are not used here.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["github.com:443", "release-assets.githubusercontent.com:443", "objects.githubusercontent.com:443"],
    network_max_bytes: 8388608,
    timeout_secs: 1800,
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["glibc"],
    systems: ["bloodloss"],
    details: "Recipe, the software catalog and installer, and Recdirstat, which shows where the space on the disk goes and how alike the two systems are. Built in the BLOODLOSS look from LevitateOS's desktop-apps source.",
    homepage: "https://github.com/LevitateOS/desktop-apps",
    license: "MIT OR Apache-2.0",
    steps: #{
        download: "Downloads the pinned BLOODLOSS desktop-apps prebuilt archive and checks its SHA-256.",
        install: "Unpacks it, keeps the two apps' programs, menu entries and icons, Recipe's polkit action, and the apps' licence and Qt notice (not the Recab app or the Updater, whose programs and policies come from the base; only their launchers and icons come from the installer), and writes them into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "rec-apps-bloodloss", version: "2026.12.30", description: "Recipe and Recdirstat, BLOODLOSS's desktop apps" };

let deps = ["desktop-libs", "backup"];

// The BLOODLOSS release asset and the digest GitHub publishes for it. Its
// paths start at usr/, so the top folder is kept (strip: false).
const SOURCES = #{
    glibc: #{
        url: "https://github.com/LevitateOS/prebuilt/releases/download/desktop-apps-0000000000000000/desktop-apps-bloodloss.tar.gz",
        sha256: "0000000000000000000000000000000000000000000000000000000000000000",
        strip: false,
        libc: "glibc",
    },
};

// What the system tree takes from the BLOODLOSS prebuilt tree.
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
];
