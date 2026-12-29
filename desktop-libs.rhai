const RECIPE_API = 1;
// desktop-libs: a Recipe group, installed into the system root (`recipe --system install desktop-libs`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a share of the packages the OS images shipped burned in until now: the same
// builds, pinned to the base and desktop locks of each OS.
//
// Hand-written: ABOUT, the seeds per C library and per OS, the accounts and
// the groups it needs (deps). Generated: desktop-libs.pins beside this file
// (the pinned packages and the group's version), written by
// `cargo xtask base groups levitate` (glibc: Fedora RPMs),
// `cargo xtask base groups acorn` (musl: Alpine APKs) and
// `cargo xtask base groups ember` (emberos: Rocky Linux RPMs) from the seeds
// below. A package more than one group needs belongs to desktop-libs.
//
// Its own seeds are the few packages more than one group names itself (PACKAGES
// below says which); the generator gives it every other package two or more
// groups' closures need.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443", "dl.rockylinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
    runtime: "minimal",
};

const ABOUT = #{
    kind: "library",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "acornos", "emberos", "bloodloss"],
    details: "What two or more of the system groups need, kept in one place so each group can be removed without taking another's libraries with it: Qt, the KDE Frameworks on LevitateOS, GTK, Mesa's libraries, codecs and the like on the desktop variants; the shared C-library packages on EmberOS. Its packages are chosen by the generator, not named by hand: every package more than one group's closure needs.",
    homepage: "https://levitateos.org",
    license: "LGPL-2.1-or-later AND LGPL-3.0-only AND GPL-2.0-or-later AND MIT AND BSD-3-Clause",
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "desktop-libs", description: "Libraries more than one system group needs" };   // version: desktop-libs.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine 3.25). emberos:
// EmberOS (Rocky Linux 10): glib2, which only network needs there since the
// firewall is recfirewall. It is named here so that this group keeps a share
// on EmberOS: without one its pins file has no EmberOS section, and Recipe
// would take LevitateOS's.
// libXScrnSaver (25 kB): lib32's 64-bit set and OnlyOffice both need it for
// presentation blanking, so it lives here rather than in either group.
// openal-soft: lib32's 64-bit set and Haruna (through mpv-libs) both need it,
// so it lives here rather than in lib32.
// musl: file, openssl and pkgconf are needed by dev-tools, dev-c and most desktop
// groups on AcornOS. lang and qt6-qttranslations: Alpine splits the translations
// off, and without them every program is in English whatever the language.
// libatomic: lib32's 64-bit set, dev-c and dev-node all need it.
// git-core, bzip2, unzip: dev-tools names them as programs it brings, but
// plasma, kwrite and ark need them too; they live here so none of those
// groups has to declare dev-tools (dev-tools declares desktop-libs).
// gobject-introspection: Orca (screen-reader) does not start without its DBus
// typelib, which Fedora's packages do not declare; plasma's upower-libs needs
// it too.
// python3-dbus: the firewalld of LevitateOS 1.3 needs it. Computers with 1.3
// read this recipe too, and their firewall group is updated by itself.
// libgcrypt and libgpg-error (here), hwinfo-libs, libx86emu and ntfs-3g-libs
// (filesystems) are kept in the pins by hand: the base of 1.3 has none of them,
// and gpg, KDE Wallet and FFmpeg need the first two. The base after 1.3 has
// them, so the next `cargo xtask base groups levitate` leaves them out again
// (docs/release-runbook.md, part 3).
// poppler-utils: printing (cups-filters) and thumbnailers both need it.
// libnotify (musl): recagent's desktop notices need notify-send, also without
// the printing group.
const PACKAGES = #{ glibc: ["libXScrnSaver", "openal-soft", "libatomic", "git-core", "bzip2", "unzip", "gobject-introspection", "python3-dbus"], musl: ["file", "openssl", "pkgconf", "lang", "qt6-qttranslations", "poppler-utils", "libnotify"], emberos: ["glib2"] };

// Accounts the packages' files or daemons need that their own
// usr/lib/sysusers.d does not make (sysusers.d `g`/`u` lines). Fedora packages
// ship sysusers.d files; Alpine packages make theirs in install scripts, which
// never run, so the AcornOS lines are written here from those scripts.
const ACCOUNTS = #{ musl: ["g camera -"] };

let deps = [];

fn configure(tree) {
    if PACKAGE_FORMAT != "apk" { return; }
    // Alpine's fonts.conf lists only /var/cache/fontconfig, where Recipe keeps
    // no files, so the root effects recipe's font caches would be lost. This
    // adds Fedora's directory, /usr/lib/fontconfig/cache, which fontconfig
    // reads (every listed cache directory is read) and which the effects run
    // writes (the first writable one is written). fonts.conf includes conf.d
    // before its own <cachedir> lines, so this one comes first; a user's
    // fc-cache on the read-only root skips it and writes the next writable
    // one (/var/cache/fontconfig, else the user's own).
    if is_file(join_path(tree, "etc/fonts/fonts.conf")) {
        put(tree, "etc/fonts/conf.d/00-system-cache.conf",
            "<?xml version=\"1.0\"?>\n<!DOCTYPE fontconfig SYSTEM \"urn:fontconfig:fonts.dtd\">\n<fontconfig>\n\t<!-- The caches the root effects recipe builds, owned by system-effects. -->\n\t<cachedir>/usr/lib/fontconfig/cache</cachedir>\n</fontconfig>\n", 0o644);
    }
}
