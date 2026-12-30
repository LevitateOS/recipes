const RECIPE_API = 1;
// login-screen-bloodloss: reclogin, the login screen of BLOODLOSS, as a Recipe
// group installed into the system root (`recipe --system install
// login-screen-bloodloss`) with a receipt, so it can be removed or replaced
// like any other group. Removed, the machine starts to its text logins.
//
// It names no packages (no PACKAGES, no pins file), so `cargo xtask base
// groups` leaves it alone, as it leaves rec-apps.
//
// The programs and their files are the OS builder's pinned prebuilt tree (the
// LevitateOS/prebuilt release `login-screen-<key16>` that `prebuilt publish
// login-screen bloodloss` assembles from blood/login: the Blood programs, the
// PAM files and guest files of tools/reclogin/dist, and the BLOODLOSS brand,
// page, backgrounds and fonts of blood/login/assets/bloodloss). The source is
// glibc only: BLOODLOSS is a glibc system. The SOURCES below follow the newest
// published key; when the programs or assets change, a new key is published
// and this source must be moved to it (by hand: nothing generates it).
//
// The libraries it links: libpam is in the base; libinput, libxkbcommon (with
// the keymaps of xkeyboard-config) come with desktop-libs.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["github.com:443", "release-assets.githubusercontent.com:443", "objects.githubusercontent.com:443"],
    // Three stripped programs, the fonts, the two background pictures and the
    // licences, rounded up.
    network_max_bytes: 16777216,
    timeout_secs: 1800,
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["glibc"],
    systems: ["bloodloss"],
    details: "reclogin, the login screen of BLOODLOSS: it lists the people who use this computer, asks for the password through the system's own login rules, and starts the desktop they choose. It draws straight to the screen, on console 7; the text logins on consoles 1 to 6 stay. Removing it leaves the text logins.",
    homepage: "https://github.com/LevitateOS/reclogin",
    license: "(MIT OR Apache-2.0) AND OFL-1.1",
    steps: #{
        download: "Downloads the pinned BLOODLOSS login-screen prebuilt archive and checks its SHA-256.",
        build: "Unpacks it and keeps the programs, the login page, the login rules (PAM), the settings file, the service, the accounts, the BLOODLOSS brand files and the guest session's files.",
        install: "Publishes the system tree for Recipe to write into the system root, with a receipt, and starts the login screen at boot.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "login-screen-bloodloss", version: "2026.12.30.3", description: "reclogin, the login screen of BLOODLOSS" };

let deps = ["desktop-libs"];

// The BLOODLOSS login-screen prebuilt: the release asset and the digest GitHub
// publishes for it. Its paths start at the tree root (etc/, usr/), so its top
// folder is kept (strip: false).
const SOURCES = #{
    glibc: #{
        url: "https://github.com/LevitateOS/prebuilt/releases/download/login-screen-8b5a00e9b1efb774/login-screen-bloodloss.tar.gz",
        sha256: "5a8d31b436df4553a52e031d28c753e96812faf8e0f4ad09a88d3aa1c16ac6c1",
        strip: false,
        libc: "glibc",
    },
};

// The account the greeter runs as, and the guest account (fixed uid and gid
// 60600, locked, home in memory at /run/reclogin/guest: reclogind uses it only
// when it is exactly this). The tree's usr/lib/sysusers.d/reclogin.conf makes
// them too (Recipe reads a change's own sysusers.d); a line made twice is
// made once. Same lines as tools/reclogin/dist/sysusers/reclogin.conf.
const ACCOUNTS = #{
    glibc: [
        "u reclogin - 'reclogin login screen' - -",
        "g guest 60600",
        "u guest 60600:60600 'Guest' /run/reclogin/guest /bin/bash",
        "u reclogin-sweep 60601 'reclogin guest sweep' - -",
    ],
};

// What the system tree takes from the BLOODLOSS prebuilt tree: [path, mode].
// The tree is assembled by distro/builder/src/login_screen.rs from blood/login
// and blood/login/assets/bloodloss. Paths are written out in full: a computed
// constant is not visible inside build. The display-manager link
// (systemd) is made in build.
const PLACED = [
    ["usr/bin/reclogind", 0o755],
    ["usr/bin/reclogin-greeter", 0o755],
    ["usr/bin/reclogin-page", 0o755],
    ["etc/pam.d/reclogin", 0o644],
    ["etc/pam.d/reclogin-autologin", 0o644],
    ["etc/reclogin.conf", 0o644],
    ["usr/lib/sysusers.d/reclogin.conf", 0o644],
    ["usr/share/reclogin/brand.json", 0o644],
    ["usr/share/licenses/reclogin/LICENSE-MIT", 0o644],
    ["usr/share/licenses/reclogin/LICENSE-APACHE", 0o644],
    ["usr/share/licenses/reclogin/THIRD-PARTY-LICENSES.txt", 0o644],
    ["usr/share/reclogin/page/page.html", 0o644],
    ["usr/share/reclogin/page/page.css", 0o644],
    ["usr/share/reclogin/backgrounds/eye-2x.png", 0o644],
    ["usr/share/reclogin/backgrounds/eye.png", 0o644],
    ["usr/share/reclogin/fonts/BloodLossClock.ttf", 0o644],
    ["usr/share/reclogin/fonts/BloodLossSerif.ttf", 0o644],
    ["usr/share/reclogin/fonts/Inter-Regular.ttf", 0o644],
    ["usr/share/reclogin/fonts/JetBrainsMono.ttf", 0o644],
    ["usr/share/reclogin/fonts/OFL-Inter.txt", 0o644],
    ["usr/share/reclogin/fonts/OFL-JetBrainsMono.txt", 0o644],
    ["usr/share/reclogin/fonts/OFL-Playfair.txt", 0o644],
    // The guest.
    ["etc/pam.d/reclogin-guest", 0o644],
    ["etc/security/limits.d/50-reclogin-guest.conf", 0o644],
    ["etc/ssh/sshd_config.d/50-reclogin-guest.conf", 0o644],
    // The guest's polkit rule: its name sorts before every other rule file
    // (tools/reclogin/docs/how-it-works.md, "The guest's polkit rule is read first").
    ["usr/share/polkit-1/rules.d/00-reclogin-guest.rules", 0o644],
    ["usr/libexec/reclogin/reclogin-guest-notice", 0o755],
    ["usr/share/reclogin/guest-home/.config/autostart/reclogin-guest-notice.desktop", 0o644],
    ["usr/lib/systemd/system/reclogin.service", 0o644],
    ["usr/lib/systemd/system/user@60600.service.d/50-reclogin-guest.conf", 0o644],
];

// The prebuilt tree is unpacked into `src.glibc`; the placed files go into the
// system tree `out`.
fn build(src, out) {
    for file in PLACED {
        let from = join_path(src.glibc, file[0]);
        if !is_file(from) { throw "the prebuilt login screen lacks /" + file[0]; }
        let dest = join_path(out, file[0]);
        mkdir(dirname(dest));
        copy_file(from, dest);
        target_mode(out, file[0], file[1]);
    }
    start_at_boot(out);
}

// Start the login screen at boot: the unit's Alias=,
// display-manager.service, which graphical.target wants (the unit has no
// WantedBy: nothing else starts it). Text logins stay on consoles 1 to 6:
// nothing is masked.
fn start_at_boot(out) {
    let unit = "usr/lib/systemd/system/reclogin.service";
    if !read_file(join_path(out, unit)).contains("Alias=display-manager.service") {
        throw "login-screen: /" + unit + " no longer names display-manager.service as its alias";
    }
    put_link(out, "etc/systemd/system/display-manager.service", "/" + unit);
}
