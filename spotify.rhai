const RECIPE_API = 1;
// spotify: Spotify's music client, installed into the system root
// (`recipe --system install spotify`) with a receipt, so it can be removed like
// any other recipe. LevitateOS only: Spotify is an upstream glibc program, and
// AcornOS's musl base cannot run it; ABOUT.libc and ABOUT.systems say so.
//
// What it installs, and where each part comes from (2026-12-13):
// - Spotify client 1.3.4.258.gc60b10b0946a for amd64 (Debian epoch 1), the
//   newest amd64 .deb in the pool that the signed stable metadata covers:
//   https://repository.spotify.com/pool/non-free/s/spotify-client/spotify-client_1.3.4.258.gc60b10b0946a_amd64.deb
//   179241028 bytes. SHA-256 of our own download of 2026-12-13, compared with
//   the SHA-256 Spotify publishes in its signed apt metadata
//   (https://repository.spotify.com/dists/stable/InRelease, 2026-11-09, and
//   its non-free/binary-amd64/Packages, which lists exactly this file with
//   this digest): 20f327441d11b202c82e65b69ec990ef631eb66605da15f41076c049acb718e4.
//   Fetched by this recipe on the user's machine and never mirrored or
//   redistributed by LevitateOS. Proprietary software under Spotify's end-user
//   agreement; fetched from Spotify and not redistributed (the same wording as
//   steam). The pool index (CDN-cached) also lists 1.3.8.620, dated after the
//   signed metadata and no longer served; testing holds a beta.
// - The whole usr/share/spotify tree (the program with RUNPATH $ORIGIN, its
//   bundled libcef.so, libEGL, libGLESv2, SwiftShader and Vulkan, pak files and
//   locales): readelf -d on spotify and the bundled .so files shows only the
//   base, desktop-libs and fonts libraries besides what is bundled (glib,
//   gtk-3, atk, cairo, pango, nss, cups, X11, dbus, gbm, m, gcc, libc) plus
//   libayatana-appindicator3, libayatana-indicator3, libayatana-ido and
//   libdbusmenu-glib, which the PACKAGES seed below brings; the program's link
//   to ../share/spotify/spotify is remade in configure().
// - The menu entry usr/share/spotify/spotify.desktop placed as
//   usr/share/applications/spotify.desktop, and the icons
//   icons/spotify-linux-*.png placed as hicolor spotify-client.png icons (the
//   desktop file names Icon=spotify-client, as the package's postinst installs
//   them).
// - usr/share/licenses/spotify/native-licenses.html from the shipped
//   Apps/native-licenses.html (the client ships no other licence text; the
//   terms are at https://www.spotify.com/legal/end-user-agreement/).
// - Left out: usr/share/spotify/apt-keys (the repository keys), the apt source
//   list, icon-cache and menu updates the package scripts make (Recipe runs no
//   scripts, and Recipe does the updates).
// - Recipe does the updates: the Linux client has no documented in-app
//   update-off setting (it updates through the apt repository, which is not
//   installed), so leaving out the repository and keys is the turn-off.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["repository.spotify.com:443", "dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443"],
    network_max_bytes: 201326592,
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "app",
    category: "media",
    libc: ["glibc"],
    systems: ["levitateos", "bloodloss"],
    details: "Spotify, the music streaming client. Needs a Spotify account and network access to Spotify. Fetched from Spotify and not redistributed by LevitateOS; proprietary software under Spotify's end-user agreement. Recipe updates it; the apt repository and keys that would update it itself are not installed. Built for glibc and LevitateOS; AcornOS (musl) cannot run it.",
    homepage: "https://www.spotify.com",
    license: "proprietary (Spotify end-user agreement; bundles CEF and third-party parts)",
    adds: #{ programs: ["spotify"], menu: ["Spotify"] },
    steps: #{
        download: "Downloads Spotify's pinned .deb from repository.spotify.com and checks its SHA-256 against Spotify's signed apt Packages, and takes each pinned Fedora package by its SHA-256.",
        install: "Unpacks the .deb natively into one system tree, without running its scripts, places the program, menu entry, icons and licences, and writes the tree into the system root with a receipt.",
    },
    keeps: [],
};

// Upstream version: Spotify client 1.3.4.258.gc60b10b0946a (the group's version is in spotify.pins).
const PACKAGE = #{ name: "spotify", description: "Spotify music streaming client" };   // version: spotify.pins

// What this group installs, by name; the generator adds what they need.
// Spotify's tray-icon libraries are in no lock: libayatana-appindicator-gtk3
// (with its ido, indicator and dbusmenu needs) is pinned here because only
// this recipe needs it. The rest is in desktop-libs, fonts and the base.
const PACKAGES = #{
    glibc: ["libayatana-appindicator-gtk3"],
};

let deps = ["desktop-libs", "fonts"];

// Spotify's .deb (glibc only, like the group). The .deb format is Recipe's
// new `deb` SOURCES kind: the ar archive's data.tar.gz is unpacked, control
// files ignored.
const SOURCES = #{
    spotify: #{
        url: "https://repository.spotify.com/pool/non-free/s/spotify-client/spotify-client_1.3.4.258.gc60b10b0946a_amd64.deb",
        sha256: "20f327441d11b202c82e65b69ec990ef631eb66605da15f41076c049acb718e4",
        strip: false,
        libc: "glibc",
    },
};

// The program whole, the menu entry, the icons as hicolor spotify-client
// icons, and the shipped third-party licence text.
const FILES = [
    ["spotify/usr/share/spotify/",                          "usr/share/spotify/"],
    ["spotify/usr/share/spotify/spotify.desktop",           "usr/share/applications/spotify.desktop"],
    ["spotify/usr/share/spotify/icons/spotify-linux-16.png", "usr/share/icons/hicolor/16x16/apps/spotify-client.png"],
    ["spotify/usr/share/spotify/icons/spotify-linux-22.png", "usr/share/icons/hicolor/22x22/apps/spotify-client.png"],
    ["spotify/usr/share/spotify/icons/spotify-linux-24.png", "usr/share/icons/hicolor/24x24/apps/spotify-client.png"],
    ["spotify/usr/share/spotify/icons/spotify-linux-32.png", "usr/share/icons/hicolor/32x32/apps/spotify-client.png"],
    ["spotify/usr/share/spotify/icons/spotify-linux-48.png", "usr/share/icons/hicolor/48x48/apps/spotify-client.png"],
    ["spotify/usr/share/spotify/icons/spotify-linux-64.png", "usr/share/icons/hicolor/64x64/apps/spotify-client.png"],
    ["spotify/usr/share/spotify/icons/spotify-linux-128.png", "usr/share/icons/hicolor/128x128/apps/spotify-client.png"],
    ["spotify/usr/share/spotify/icons/spotify-linux-256.png", "usr/share/icons/hicolor/256x256/apps/spotify-client.png"],
    ["spotify/usr/share/spotify/icons/spotify-linux-512.png", "usr/share/icons/hicolor/512x512/apps/spotify-client.png"],
    ["spotify/usr/share/spotify/Apps/native-licenses.html", "usr/share/licenses/spotify/native-licenses.html"],
];

// The command link (the .deb's link is left out with the rest of usr/bin) and
// removal of the repository keys, which must not be installed.
fn configure(tree) {
    rm(join_path(tree, "usr/share/spotify/apt-keys"));
    put_link(tree, "usr/bin/spotify", "/usr/share/spotify/spotify");
}
