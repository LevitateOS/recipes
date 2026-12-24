const RECIPE_API = 1;
// firewall: a Recipe group, installed into the system root (`recipe --system install firewall`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a share of the packages the OS images shipped burned in until now: the same
// builds, pinned to the base and desktop locks of each OS.
//
// Hand-written: ABOUT, the seeds per C library and per OS, the accounts and
// the groups it needs (deps). Generated: firewall.pins beside this file (the
// pinned packages and the group's version), written by
// `cargo xtask base groups levitate` (glibc: Fedora RPMs),
// `cargo xtask base groups acorn` (musl: Alpine APKs) and
// `cargo xtask base groups ember` (emberos: Rocky Linux RPMs) from the seeds
// below. A package more than one group needs belongs to desktop-libs.
//
// The public zone refuses incoming connections except SSH, DHCPv6 replies and
// mDNS on every system. On EmberOS (HOST_OS_ID "emberos") the web console's
// TCP 9090 is deliberately not opened by default; an administrator opens it
// only on a trusted network.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443", "dl.rockylinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "acornos", "emberos"],
    details: "The firewalld firewall, with its settings. On LevitateOS it also carries Plasma's firewall page, on AcornOS firewall-config; on EmberOS (headless server) it is firewalld alone with no graphical settings, and the public zone refuses incoming connections except SSH, DHCPv6 and mDNS. The web console's port 9090 is not opened by default.",
    homepage: "https://firewalld.org",
    license: "GPL-2.0-or-later",
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "firewall", description: "The firewalld firewall, with its settings" };   // version: firewall.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine 3.25). emberos:
// EmberOS (Rocky Linux 10, headless: firewalld alone).
const PACKAGES = #{
    glibc: ["firewalld", "plasma-firewall", "plasma-firewall-firewalld"],
    musl:  ["firewalld", "firewalld-gui"],
    emberos: ["firewalld"],
};

let deps = ["desktop-libs"];

fn configure(tree) {
    tree_text(tree, "usr/lib/firewalld/zones/public.xml");
    let zone = "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<zone>\n  <short>Public</short>\n";
    // mdns stays: printers answer discovery by multicast to UDP 5353, which
    // conntrack does not count as a reply (avahi, recipes/printing.rhai).
    // EmberOS's web console listens on 9090 only after its socket is activated;
    // the public zone leaves that port closed until an administrator opens it
    // on a trusted network. The web-console recipe installs a `recweb`
    // firewalld service definition for that purpose.
    zone += "  <description>Incoming connections are refused, except replies, ssh, DHCPv6 and mDNS.</description>\n";
    zone += "  <service name=\"ssh\"/>\n  <service name=\"dhcpv6-client\"/>\n  <service name=\"mdns\"/>\n";
    zone += "  <forward/>\n</zone>\n";
    put(tree, "etc/firewalld/zones/public.xml", zone, 0o644);
    enable_service(tree, "firewalld.service", "firewalld");
    // Early default-deny nftables ruleset loaded before network starts so
    // firewalld can start asynchronously without delaying the critical path.
    let early_nft = "table inet rec_early_firewall {\n"
        + "    chain input {\n"
        + "        type filter hook input priority filter; policy drop;\n"
        + "        iifname \"lo\" accept\n"
        + "        ct state established,related accept\n"
        + "        ct state invalid drop\n"
        + "        ip protocol icmp accept\n"
        + "        ip6 nexthdr ipv6-icmp accept\n"
        + "        tcp dport 22 accept\n"
        + "        udp dport 546 accept\n"
        + "        udp dport 5353 accept\n"
        + "    }\n"
        + "    chain forward {\n"
        + "        type filter hook forward priority filter; policy accept;\n"
        + "    }\n"
        + "    chain output {\n"
        + "        type filter hook output priority filter; policy accept;\n"
        + "    }\n"
        + "}\n";
    put(tree, "etc/nftables/early-firewall.nft", early_nft, 0o644);
    // Keep rules in place on shutdown so firewalld stops quickly without
    // tearing down nftables tables.
    if PACKAGE_FORMAT == "rpm" {
        let conf_src = if exists(join_path(tree, "etc/firewalld/firewalld-standard.conf")) {
            "etc/firewalld/firewalld-standard.conf"
        } else {
            "etc/firewalld/firewalld.conf"
        };
        let conf = tree_text(tree, conf_src);
        conf = conf.replace("CleanupOnExit=yes", "CleanupOnExit=no");
        put(tree, "etc/firewalld/firewalld.conf", conf, 0o644);
        let early_unit = "[Unit]\nDescription=Early default-deny nftables ruleset before firewalld\n"
            + "DefaultDependencies=no\nBefore=network-pre.target\nWants=network-pre.target\n\n"
            + "[Service]\nType=oneshot\nRemainAfterExit=yes\n"
            + "ExecStart=/usr/sbin/nft -f /etc/nftables/early-firewall.nft\n\n"
            + "[Install]\nWantedBy=sysinit.target\n";
        put(tree, "usr/lib/systemd/system/early-firewall.service", early_unit, 0o644);
        put_link(tree, "etc/systemd/system/sysinit.target.wants/early-firewall.service", "/usr/lib/systemd/system/early-firewall.service");
        put(tree, "etc/systemd/system/firewalld.service.d/50-async-boot.conf",
            "[Unit]\nBefore=\nAfter=early-firewall.service dbus.socket\n\n[Service]\nExecStartPost=-/usr/sbin/nft delete table inet rec_early_firewall\nTimeoutStopSec=3\n",
            0o644);
    } else if PACKAGE_FORMAT == "apk" {
        if exists(join_path(tree, "etc/firewalld/firewalld.conf")) {
            let conf = tree_text(tree, "etc/firewalld/firewalld.conf");
            conf = conf.replace("CleanupOnExit=yes", "CleanupOnExit=no");
            put(tree, "etc/firewalld/firewalld.conf", conf, 0o644);
        }
        let early_init = "#!/sbin/openrc-run\ndescription=\"Early default-deny nftables ruleset before firewalld\"\n\n"
            + "depend() {\n    before net\n}\n\n"
            + "start() {\n    /usr/sbin/nft -f /etc/nftables/early-firewall.nft\n}\n";
        put(tree, "etc/init.d/early-firewall", early_init, 0o755);
        put_link(tree, "etc/runlevels/boot/early-firewall", "/etc/init.d/early-firewall");
        put(tree, "etc/conf.d/firewalld",
            "rc_after=\"reclogin\"\nstart_post() {\n    /usr/sbin/nft delete table inet rec_early_firewall 2>/dev/null || true\n}\n",
            0o644);
    }
    // What Fedora's install script chooses for a system that is none of its
    // editions (Alpine's package carries the same choices as files): the
    // standard settings, and the polkit rules under which an administrator's
    // password allows a change: without that file polkit does not know the
    // actions firewalld asks it about.
    for pair in [["etc/firewalld/firewalld.conf", "firewalld-standard.conf"],
                 ["usr/share/polkit-1/actions/org.fedoraproject.FirewallD1.policy", "org.fedoraproject.FirewallD1.server.policy.choice"]] {
        if exists(join_path(tree, pair[0])) { continue; }
        tree_text(tree, dirname(pair[0]) + "/" + pair[1]);
        put_link(tree, pair[0], pair[1]);
    }
}
