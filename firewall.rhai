const RECIPE_API = 1;
// firewall: a Recipe group, installed into the system root (`recipe --system install firewall`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// recfirewall, our own firewall (tools/recfirewall, docs/recfirewall.md), and
// the distribution's nftables, whose program `nft` it loads its rules with.
//
// Hand-written: ABOUT, the seeds per C library and per OS, the pin of
// recfirewall (SOURCES) and the groups it needs (deps). Generated:
// firewall.pins beside this file (the pinned packages and the group's
// version), written by `cargo xtask base groups levitate` (glibc: Fedora RPMs),
// `cargo xtask base groups acorn` (musl: Alpine APKs) and
// `cargo xtask base groups ember` (emberos: Rocky Linux RPMs) from the seeds
// below. A package more than one group needs belongs to desktop-libs.
//
// recfirewall and its files are the LevitateOS/prebuilt release `tools-<key16>`
// that `prebuilt publish tools recfirewall` makes from tools/recfirewall (the
// prebuilt family `tools`; its archive is the URL in SOURCES). It is one static
// musl program, so the same archive serves all three systems. The archive holds,
// flat at its root: recfirewall, THIRD-PARTY-LICENSES.txt, LICENSE-MIT,
// LICENSE-APACHE and the files of tools/recfirewall/data. The key changes with
// the program, the notice or any of those files; when it does, publish the new
// archive and move SOURCES below to its key and SHA-256 by hand: nothing
// generates them.
//
// /etc/recfirewall.toml says what may come in: SSH, and discovery by multicast
// (printers answer it to UDP 5353, which conntrack does not count as a reply;
// avahi, recipes/printing.rhai). Replies, DHCPv6 replies and ICMP always may.
// The web console's TCP 9090 is closed until somebody opens it.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443", "dl.rockylinux.org:443", "github.com:443", "release-assets.githubusercontent.com:443", "objects.githubusercontent.com:443"],
    // recfirewall's archive; Recipe adds the pins' bytes.
    network_max_bytes: 4194304,
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "acornos", "emberos"],
    details: "recfirewall, a firewall your AI can manage, and the nftables program it loads its rules with. One file, /etc/recfirewall.toml, says what may reach this computer, from where and why; everything else is refused. It comes with SSH and the discovery of printers and other devices open. A small service holds the rules, so that no other program can change or wipe them. `recfirewall state` shows what is open. At its first start it takes over the ports that were opened in firewalld.",
    homepage: "https://github.com/LevitateOS/LevitateOS/tree/master/tools/recfirewall",
    license: "(MIT OR Apache-2.0) AND GPL-2.0-only",
    steps: #{
        download: "Takes each pinned package and the pinned recfirewall prebuilt by their SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror, and GitHub.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, adds recfirewall with its settings and its service, enabled at boot, and writes the tree into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "firewall", description: "recfirewall, a firewall your AI can manage" };   // version: firewall.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine 3.25). emberos:
// EmberOS (Rocky Linux 10).
const PACKAGES = #{
    glibc: ["nftables"],
    musl:  ["nftables"],
    emberos: ["nftables"],
};

let deps = ["desktop-libs"];

// The archive is the tools family's: files directly at its root, nothing to strip.
const SOURCES = #{
    recfirewall: #{
        url: "https://github.com/LevitateOS/prebuilt/releases/download/tools-d00327a5143a9bf0/tools-recfirewall.tar.gz",
        sha256: "070615ae25b4dd48cb9557beaa706873dde57da10e3acfb777c8fd6959d374c1",
        strip: false,
    },
};

const FILES = [
    ["recfirewall/recfirewall", "usr/bin/recfirewall", 0o755],
    ["recfirewall/recfirewall.toml", "etc/recfirewall.toml", 0o644],
    ["recfirewall/org.levitateos.recfirewall.policy", "usr/share/polkit-1/actions/org.levitateos.recfirewall.policy", 0o644],
    ["recfirewall/LICENSE-MIT", "usr/share/licenses/firewall/LICENSE-MIT", 0o644],
    ["recfirewall/LICENSE-APACHE", "usr/share/licenses/firewall/LICENSE-APACHE", 0o644],
    ["recfirewall/THIRD-PARTY-LICENSES.txt", "usr/share/licenses/firewall/THIRD-PARTY-LICENSES.txt", 0o644],
];

fn configure(tree, src) {
    if PACKAGE_FORMAT == "rpm" {
        let unit = "usr/lib/systemd/system/recfirewall.service";
        let text = read_file(join_path(src.recfirewall, "recfirewall.service"));
        if !text.contains("WantedBy=sysinit.target") {
            throw "firewall: recfirewall.service no longer names sysinit.target in WantedBy";
        }
        put(tree, unit, text, 0o644);
        // Enabled in /usr and not in /etc, where `systemctl enable` makes its
        // links: two roots share /etc, and an older one starts firewalld.
        put_link(tree, "usr/lib/systemd/system/sysinit.target.wants/recfirewall.service", "../recfirewall.service");
        // Releases up to 1.3 have firewalld. After an update of the running
        // root it runs on until the next start, with its rules. When
        // recfirewall is started before that, firewalld would go on refusing
        // what recfirewall lets in. So it goes, once recfirewall's own rules
        // are in force: the service is ready then, and never earlier.
        put(tree, "usr/lib/systemd/system/recfirewall.service.d/50-firewalld.conf",
            "# After an update from 1.3 or older firewalld may still run. It stops when the\n"
            + "# rules of recfirewall are in force, so that there is no moment without rules.\n"
            + "[Service]\n"
            + "ExecStartPost=-+/bin/sh -c 'if systemctl --quiet is-active firewalld.service; then systemctl stop firewalld.service; fi'\n", 0o644);
    } else if PACKAGE_FORMAT == "apk" {
        put(tree, "etc/init.d/recfirewall", read_file(join_path(src.recfirewall, "recfirewall.openrc")), 0o755);
        // In the runlevel `boot`, before the network. The link is a file of this
        // root's own /etc, below the settings that two roots share.
        put_link(tree, "etc/runlevels/boot/recfirewall", "/etc/init.d/recfirewall");
    }
}
