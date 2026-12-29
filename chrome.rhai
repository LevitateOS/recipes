const RECIPE_API = 1;
// chrome: Google Chrome, installed into the system root (`recipe --system install chrome`)
// with a receipt, so it can be removed like any other recipe. LevitateOS only:
// Chrome is an upstream glibc program, and AcornOS's musl base cannot run it
// (ABOUT.libc and ABOUT.systems say so); see docs/product-handoff.md section 2.5.
//
// What it installs, and where each part comes from (2026-12-17):
// - Google Chrome stable 159.0.8154.112-1 for x86_64, the versioned RPM
//   https://dl.google.com/linux/chrome/rpm/stable/x86_64/google-chrome-stable-159.0.8154.112-1.x86_64.rpm
//   154918749 bytes. SHA-256 of our own download of 2026-12-17, compared with
//   the SHA-256 Google publishes in its signed yum primary metadata
//   (https://dl.google.com/linux/chrome/rpm/stable/x86_64/repodata/primary.xml.gz,
//   repomd.xml.asc signed by Google's Linux Packages key): the metadata lists
//   exactly this file with this digest. Fetched by this recipe on the user's
//   machine and never mirrored or redistributed by LevitateOS. Proprietary
//   software under Google Chrome's terms; fetched from Google and not
//   redistributed (the same wording as steam).
// - The whole /opt/google/chrome tree (the program, its bundled libraries
//   libvk_swiftshader.so, libvulkan.so.1, libqt shims, liboptimization_guide,
//   the Widevine CDM with its LICENSE, pak files, locales, icons
//   product_logo_*.png): readelf -d on chrome and the bundled .so files shows
//   only the base, desktop-libs and fonts libraries besides what is bundled
//   (glib, gio, nspr, nss, atk, dbus, cups, expat, xcb, xkbcommon, asound, gbm,
//   X11, cairo, pango, udev, m, gcc, libc and the bundled Vulkan/SwiftShader;
//   libqt5_shim.so needs Qt5, which the desktop does not ship, so it is left
//   out while libqt6_shim.so is kept). A system tree may own opt/: Recipe's
//   system.rs allowed() refuses only boot, var, home, root, proc, sys, dev,
//   run, tmp, lost+found and the recab/receipt paths, so opt/ is allowed, and
//   no catalog recipe forbids it; keeping /opt preserves Chrome's own paths.
// - chrome-sandbox is setuid root in the RPM (4755); FILES keeps it
//   0o4755, as xlibre.rhai does for Xorg.wrap (in a system tree the mode goes
//   into the target metadata).
// - The menu entries usr/share/applications/google-chrome.desktop and
//   com.google.Chrome.desktop (the latter carries NoDisplay=true, so only one
//   shows in menus; it matches the XDG portal app id while the former keeps
//   the default-browser settings), the appdata file, the man pages and the
//   GNOME default-apps snippet, at their own paths. The icons
//   product_logo_*.png are also placed as hicolor google-chrome.png icons.
// - usr/share/licenses/chrome/WidevineCdm-LICENSE from the shipped Widevine
//   LICENSE (Google ships no separate Chrome EULA in the RPM).
// - Left out: etc/cron.daily/google-chrome (the updater that adds Google's yum
//   repository; Recipe does the updates), the repository itself, the NSS and
//   udev compat symlinks and the icon/desktop caches the package scripts make
//   (Recipe runs no scripts). The empty /usr/bin/google-chrome placeholder is
//   left out; configure() links both /usr/bin/google-chrome-stable and
//   /usr/bin/google-chrome to /opt/google/chrome/google-chrome.
// - Recipe does the updates: on Linux Chrome does not update itself (it relies
//   on the package), and the component updater is turned off with the
//   documented ComponentUpdatesEnabled=false policy in
//   etc/opt/chrome/policies/managed/recipe.json.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.google.com:443"],
    network_max_bytes: 167772160,
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "app",
    category: "web",
    libc: ["glibc"],
    systems: ["levitateos", "bloodloss"],
    details: "Google Chrome, Google's web browser. Unlike Chromium (the chromium recipe) it carries Widevine, so Netflix and the Spotify web player play in it. Fetched from Google and not redistributed by LevitateOS; proprietary software under Google Chrome's terms. Recipe updates it; its own updater (the cron job and repository) is not installed and the component updater is turned off. Built for glibc and LevitateOS; AcornOS (musl) cannot run it.",
    homepage: "https://www.google.com/chrome/",
    license: "proprietary (Google Chrome Terms; bundles Widevine CDM)",
    adds: #{ programs: ["google-chrome", "google-chrome-stable"], menu: ["Google Chrome"] },
    steps: #{
        download: "Downloads Google's pinned Chrome RPM from dl.google.com and checks its SHA-256 against Google's signed yum metadata.",
        install: "Unpacks the RPM natively into one system tree, without running its scripts, places the program, menu entries, icons and Widevine licence, links the commands and turns off the component updater, and writes the tree into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "chrome", version: "159.0.8154.112-1", description: "Google Chrome web browser" };

let deps = ["desktop-libs", "fonts"];

// Google's RPM (glibc only, like the group).
const SOURCES = #{
    chrome: #{
        url: "https://dl.google.com/linux/chrome/rpm/stable/x86_64/google-chrome-stable-159.0.8154.112-1.x86_64.rpm",
        sha256: "0bcf3999f80ae2a4760ee0e8f520522256e1a9be1f64954609771d77b7e53acb",
        format: "rpm",
        strip: false,
        libc: "glibc",
    },
};

// The program whole, then the setuid helper with its mode, the menu entries,
// app data, man pages, icons and the Widevine licence. The Qt5 shim is left
// out (Qt5 is not in the desktop); the Qt6 shim stays. One source: paths are
// inside it, without its name.
const FILES = [
    ["opt/google/chrome/",                       "opt/google/chrome/"],
    ["opt/google/chrome/chrome-sandbox",         "opt/google/chrome/chrome-sandbox", 0o4755],
    ["usr/share/applications/google-chrome.desktop", "usr/share/applications/google-chrome.desktop"],
    ["usr/share/applications/com.google.Chrome.desktop", "usr/share/applications/com.google.Chrome.desktop"],
    ["usr/share/appdata/google-chrome.appdata.xml", "usr/share/appdata/google-chrome.appdata.xml"],
    ["usr/share/gnome-control-center/default-apps/google-chrome.xml", "usr/share/gnome-control-center/default-apps/google-chrome.xml"],
    ["usr/share/man/man1/google-chrome.1.gz",    "usr/share/man/man1/google-chrome.1.gz"],
    ["usr/share/man/man1/google-chrome-stable.1.gz", "usr/share/man/man1/google-chrome-stable.1.gz"],
    ["opt/google/chrome/product_logo_16.png",    "usr/share/icons/hicolor/16x16/apps/google-chrome.png"],
    ["opt/google/chrome/product_logo_24.png",    "usr/share/icons/hicolor/24x24/apps/google-chrome.png"],
    ["opt/google/chrome/product_logo_32.png",    "usr/share/icons/hicolor/32x32/apps/google-chrome.png"],
    ["opt/google/chrome/product_logo_48.png",    "usr/share/icons/hicolor/48x48/apps/google-chrome.png"],
    ["opt/google/chrome/product_logo_64.png",    "usr/share/icons/hicolor/64x64/apps/google-chrome.png"],
    ["opt/google/chrome/product_logo_128.png",   "usr/share/icons/hicolor/128x128/apps/google-chrome.png"],
    ["opt/google/chrome/product_logo_256.png",   "usr/share/icons/hicolor/256x256/apps/google-chrome.png"],
    ["opt/google/chrome/WidevineCdm/LICENSE",    "usr/share/licenses/chrome/WidevineCdm-LICENSE"],
];

// The commands (the RPM's empty placeholder is left out) and the policy that
// turns off the component updater, so Recipe is the only way Chrome changes.
fn build(src, out) {
    rm(join_path(out, "opt/google/chrome/libqt5_shim.so"));
    put_link(out, "usr/bin/google-chrome-stable", "/opt/google/chrome/google-chrome");
    put_link(out, "usr/bin/google-chrome", "/opt/google/chrome/google-chrome");
    put(out, "etc/opt/chrome/policies/managed/recipe.json", "{\n  \"ComponentUpdatesEnabled\": false\n}\n", 0o644);
}
