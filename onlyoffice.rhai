const RECIPE_API = 1;
// onlyoffice: ONLYOFFICE Desktop Editors, installed into the system root
// (`recipe --system install onlyoffice`) with a receipt, so it can be removed
// like any other recipe. LevitateOS only: it is an upstream glibc program that
// bundles its own Qt5, and AcornOS's musl base cannot run it; ABOUT.libc and
// ABOUT.systems say so.
//
// What it installs, and where each part comes from (2026-12-13):
// - ONLYOFFICE Desktop Editors 10.0.0 for x86_64, upstream's newest stable RPM
//   https://github.com/ONLYOFFICE/DesktopEditors/releases/download/v10.0.0/onlyoffice-desktopeditors.x86_64.rpm
//   291312381 bytes. SHA-256 of our own download of 2026-12-13, compared with
//   the SHA-256 GitHub publishes as the asset digest
//   (2572599736765cef388f9a16aa8e89706919e2421c67d3b2db180c18db49c6bf).
//   Fetched by this recipe on the user's machine and never mirrored or
//   redistributed by LevitateOS.
// - The whole /opt/onlyoffice/desktopeditors tree (the program DesktopEditors,
//   its bundled Qt5, ICU, CEF, converters and plugins): readelf -d on
//   DesktopEditors and the bundled .so files shows bundled Qt5/ICU/CEF via
//   RPATH $ORIGIN plus only the base, desktop-libs and fonts libraries besides
//   (X11, cups, gtk-3, notify, xcb, dbus, glib, m, gcc, libc). A system tree may
//   own opt/: Recipe's system.rs allowed() refuses only the shared/runtime and
//   reserved paths, so opt/ is allowed; keeping /opt preserves the program's
//   own RPATH and the launcher script's /opt path.
// - chrome-sandbox ships 0644 in the RPM (not setuid); it is installed 0755,
//   without the setuid bit.
// - The launcher scripts usr/bin/onlyoffice-desktopeditors and the
//   desktopeditors link, the menu entry
//   usr/share/applications/onlyoffice-desktopeditors.desktop, the hicolor
//   icons and the licence texts under usr/share/licenses/onlyoffice (the
//   RPM's licences plus the shipped LICENSE.txt).
// - Left out: usr/lib/.build-id links, documentation, and the postuninstall
//   cleanup of two stale mime files (Recipe runs no scripts). The RPM ships no
//   repository file, cron job or update service for Linux.
// - Recipe does the updates: the Linux build has no documented in-app
//   update-off setting (it updates through the package), so there is nothing
//   further to turn off.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["github.com:443", "release-assets.githubusercontent.com:443", "objects.githubusercontent.com:443", "dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443"],
    network_max_bytes: 314572800,
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "app",
    category: "office",
    libc: ["glibc"],
    systems: ["levitateos", "bloodloss"],
    details: "ONLYOFFICE Desktop Editors, the office suite for documents, spreadsheets and presentations. Fetched from ONLYOFFICE and not redistributed by LevitateOS. Recipe updates it; it has no update repository or service on Linux to turn off. Built for glibc and LevitateOS; AcornOS (musl) cannot run it.",
    homepage: "https://www.onlyoffice.com/desktop.aspx",
    license: "AGPL-3.0-only AND LGPL-3.0-only AND CC-BY-SA-4.0 AND MIT AND BSD-3-Clause AND Apache-2.0",
    adds: #{ programs: ["onlyoffice-desktopeditors", "desktopeditors"], menu: ["ONLYOFFICE"] },
    steps: #{
        download: "Downloads ONLYOFFICE's pinned RPM from GitHub and checks its SHA-256 against the asset digest GitHub publishes, and takes each pinned Fedora package by its SHA-256.",
        install: "Unpacks the RPM natively into one system tree, without running its scripts, places the program, launchers, menu entry, icons and licences, and writes the tree into the system root with a receipt.",
    },
    keeps: [],
};

// Upstream version: ONLYOFFICE Desktop Editors 10.0.0 (the group's version is in onlyoffice.pins).
const PACKAGE = #{ name: "onlyoffice", description: "ONLYOFFICE Desktop Editors office suite" };   // version: onlyoffice.pins

// What this group installs, by name; the generator adds what they need.
// OnlyOffice's small run-time need in no lock (boost-filesystem for the
// program) is pinned here because only this recipe needs it. libXScrnSaver
// for presentation blanking lives in desktop-libs, which this recipe depends
// on; curl for its network code comes from the base. Fonts come from the
// fonts group in deps.
const PACKAGES = #{
    glibc: ["boost-filesystem"],
};

let deps = ["desktop-libs", "fonts"];

// ONLYOFFICE's RPM (glibc only, like the group).
const SOURCES = #{
    onlyoffice: #{
        url: "https://github.com/ONLYOFFICE/DesktopEditors/releases/download/v10.0.0/onlyoffice-desktopeditors.x86_64.rpm",
        sha256: "2572599736765cef388f9a16aa8e89706919e2421c67d3b2db180c18db49c6bf",
        format: "rpm",
        strip: false,
        libc: "glibc",
    },
};

// The program whole, the sandbox executable but not setuid, the launcher, the
// menu entry, the icons and the licence texts.
const FILES = [
    ["onlyoffice/opt/onlyoffice/desktopeditors/", "opt/onlyoffice/desktopeditors/"],
    ["onlyoffice/opt/onlyoffice/desktopeditors/chrome-sandbox", "opt/onlyoffice/desktopeditors/chrome-sandbox", 0o755],
    ["onlyoffice/usr/bin/onlyoffice-desktopeditors", "usr/bin/onlyoffice-desktopeditors", 0o755],
    ["onlyoffice/usr/share/applications/onlyoffice-desktopeditors.desktop", "usr/share/applications/onlyoffice-desktopeditors.desktop"],
    ["onlyoffice/usr/share/icons/hicolor/16x16/apps/onlyoffice-desktopeditors.png", "usr/share/icons/hicolor/16x16/apps/onlyoffice-desktopeditors.png"],
    ["onlyoffice/usr/share/icons/hicolor/24x24/apps/onlyoffice-desktopeditors.png", "usr/share/icons/hicolor/24x24/apps/onlyoffice-desktopeditors.png"],
    ["onlyoffice/usr/share/icons/hicolor/32x32/apps/onlyoffice-desktopeditors.png", "usr/share/icons/hicolor/32x32/apps/onlyoffice-desktopeditors.png"],
    ["onlyoffice/usr/share/icons/hicolor/48x48/apps/onlyoffice-desktopeditors.png", "usr/share/icons/hicolor/48x48/apps/onlyoffice-desktopeditors.png"],
    ["onlyoffice/usr/share/icons/hicolor/64x64/apps/onlyoffice-desktopeditors.png", "usr/share/icons/hicolor/64x64/apps/onlyoffice-desktopeditors.png"],
    ["onlyoffice/usr/share/icons/hicolor/128x128/apps/onlyoffice-desktopeditors.png", "usr/share/icons/hicolor/128x128/apps/onlyoffice-desktopeditors.png"],
    ["onlyoffice/usr/share/icons/hicolor/256x256/apps/onlyoffice-desktopeditors.png", "usr/share/icons/hicolor/256x256/apps/onlyoffice-desktopeditors.png"],
    ["onlyoffice/usr/share/licenses/onlyoffice-desktopeditors/LICENSE", "usr/share/licenses/onlyoffice/LICENSE"],
    ["onlyoffice/usr/share/licenses/onlyoffice-desktopeditors/LICENSE-CC.txt", "usr/share/licenses/onlyoffice/LICENSE-CC.txt"],
    ["onlyoffice/usr/share/licenses/onlyoffice-desktopeditors/3DPARTYLICENSE", "usr/share/licenses/onlyoffice/3DPARTYLICENSE"],
    ["onlyoffice/opt/onlyoffice/desktopeditors/LICENSE.txt", "usr/share/licenses/onlyoffice/LICENSE.txt"],
];

// The short launcher name, as the RPM ships it (a link to the script).
fn configure(tree) {
    put_link(tree, "usr/bin/desktopeditors", "onlyoffice-desktopeditors");
}
