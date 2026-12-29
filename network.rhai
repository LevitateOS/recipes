const RECIPE_API = 1;
// network: a Recipe group, installed into the system root (`recipe --system install network`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a share of the packages the OS images shipped burned in until now: the same
// builds, pinned to the base and desktop locks of each OS.
//
// Hand-written: ABOUT, the seeds per C library and per OS, the accounts and
// the groups it needs (deps). Generated: network.pins beside this file (the
// pinned packages and the group's version), written by
// `cargo xtask base groups levitate` (glibc: Fedora RPMs),
// `cargo xtask base groups acorn` (musl: Alpine APKs) and
// `cargo xtask base groups ember` (emberos: Rocky Linux RPMs) from the seeds
// below. A package more than one group needs belongs to desktop-libs.
//
// Recipe downloads the pins for this system, unpacks them into one system tree
// without running their scripts (var/ only as state seeds), calls configure,
// and finishes the tree with the accounts below.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443", "dl.rockylinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
    runtime: "minimal",
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "acornos", "emberos", "bloodloss"],
    details: "NetworkManager, which brings wired networks up and keeps them up; nmcli comes with it. On LevitateOS and AcornOS it also carries WiFi support over wpa_supplicant for wireless networks. On EmberOS (headless server) it is wired-only: no WiFi, no wpa_supplicant.",
    homepage: "https://networkmanager.dev",
    license: "GPL-2.0-or-later AND LGPL-2.1-or-later AND BSD-3-Clause",
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "network", description: "NetworkManager (WiFi on desktop variants, wired-only on EmberOS)" };   // version: network.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine 3.25). emberos:
// EmberOS (Rocky Linux 10, wired-only: NetworkManager without WiFi).
const PACKAGES = #{
    glibc: ["NetworkManager", "NetworkManager-wifi", "wpa_supplicant"],
    musl:  ["networkmanager", "networkmanager-cli", "networkmanager-wifi", "wpa_supplicant"],
    emberos: ["NetworkManager"],
};

// Accounts the packages' files or daemons need that their own
// usr/lib/sysusers.d does not make (sysusers.d `g`/`u` lines). Fedora packages
// ship sysusers.d files; Alpine packages make theirs in install scripts, which
// never run, so the AcornOS lines are written here from those scripts.
const ACCOUNTS = #{ musl: ["g plugdev -"] };

let deps = ["desktop-libs"];

// AcornOS only (configure). NetworkManager is up long before the network is, so
// a share would be mounted too early: with one in fstab, wait up to 30 seconds
// for the connections of the boot, after the login screen so it waits for
// nothing. Without one, or without a network, the service just goes on.
const NETMOUNT_CONF = `# Mounts the network shares of /etc/fstab (see network.rhai).
rc_need="networkmanager"
rc_after="reclogin"

start_pre() {
    if awk '
        $1 ~ /^#/ || $4 ~ /(^|,)noauto(,|$)/ { next }
        $3 ~ /^(nfs|nfs4|cifs|smb3)$/ || $4 ~ /(^|,)_netdev(,|$)/ { found = 1 }
        END { exit !found }
    ' /etc/fstab 2>/dev/null; then
        nm-online -s -q -t 30 || true
    fi
    return 0
}
`;

// NetworkManager starts at boot: this group enables it, in the system root it
// is installed into and in the live overlay.
fn configure(tree) {
    enable_service(tree, "NetworkManager.service", "networkmanager");
    if PACKAGE_FORMAT == "apk" {
        // Network shares of /etc/fstab. OpenRC names a service after its link,
        // and netmount.networkmanager reads conf.d/netmount (the base's file)
        // and then its own, so the base's files stay as they are. The boot
        // script is only a link, so it is enabled by hand.
        put_link(tree, "etc/init.d/netmount.networkmanager", "netmount");
        put(tree, "etc/conf.d/netmount.networkmanager", NETMOUNT_CONF, 0o644);
        put_link(tree, "etc/runlevels/default/netmount.networkmanager", "/etc/init.d/netmount.networkmanager");
    }
    if PACKAGE_FORMAT != "rpm" { return; }
    // The two units NetworkManager.service names in its Also= lines. The
    // dispatcher runs the scripts of dispatcher.d when a connection changes
    // (chrony's among them) and D-Bus starts it by this alias. wait-online is
    // what network-online.target waits for; nothing runs it unless a unit
    // wants that target.
    let units = "/usr/lib/systemd/system/";
    for unit in ["NetworkManager-dispatcher.service", "NetworkManager-wait-online.service"] { tree_text(tree, units.sub_string(1) + unit); }
    put_link(tree, "etc/systemd/system/dbus-org.freedesktop.nm-dispatcher.service", units + "NetworkManager-dispatcher.service");
    put_link(tree, "etc/systemd/system/network-online.target.wants/NetworkManager-wait-online.service", units + "NetworkManager-wait-online.service");
}
