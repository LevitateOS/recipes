const RECIPE_API = 1;
// network-ui: a Recipe group, installed into the system root (`recipe --system install network-ui`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a share of the packages the OS images shipped burned in until now: the same
// builds, pinned to the base and desktop locks of each OS.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: network-ui.pins beside this file (the pinned packages and
// the group's version), written by `cargo xtask base groups levitate` (glibc:
// Fedora RPMs) and `cargo xtask base groups acorn` (musl: Alpine APKs) from the
// seeds below. A package more than one group needs belongs to desktop-libs.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "acornos", "bloodloss"],
    details: "The desktop's network applet and settings (Plasma's on LevitateOS, nm-applet on AcornOS) and NetworkManager's OpenVPN support.",
    homepage: "https://networkmanager.dev",
    license: "GPL-2.0-or-later AND LGPL-2.1-or-later",
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "network-ui", description: "Network settings in the desktop, with OpenVPN" };   // version: network-ui.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine 3.25).
// networkmanager-openvpn-gui is the settings page nm-applet needs; it brings the
// OpenVPN support itself.
const PACKAGES = #{
    glibc: ["plasma-nm", "NetworkManager-openvpn", "plasma-nm-openvpn"],
    musl:  ["network-manager-applet", "networkmanager-openvpn-gui"],
};

// Accounts the packages' files or daemons need that their own
// usr/lib/sysusers.d does not make (sysusers.d `g`/`u` lines). Fedora packages
// ship sysusers.d files; Alpine packages make theirs in install scripts, which
// never run, so the AcornOS lines are written here from those scripts.
// nm-openvpn: NetworkManager's connections. openvpn: OpenVPN's own service, which
// runs as it for a server configuration (started only by hand).
const ACCOUNTS = #{
    musl: [
        "g nm-openvpn -", "u nm-openvpn - 'NetworkManager OpenVPN' /var/empty /sbin/nologin",
        "g openvpn -", "u openvpn - 'OpenVPN' /dev/null /sbin/nologin",
    ],
};

let deps = ["desktop-libs", "network"];
