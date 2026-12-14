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
// On EmberOS (HOST_OS_ID "emberos") the public zone also opens TCP 9090, the
// port of the web-console group's recweb.socket; the other systems' zone is
// unchanged.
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
    details: "The firewalld firewall, with its settings. On LevitateOS it also carries Plasma's firewall page, on AcornOS firewall-config; on EmberOS (headless server) it is firewalld alone with no graphical settings, and its public zone also opens TCP 9090 for the web console (recipe web-console).",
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
    // EmberOS only: TCP 9090 is open for the web console (recipes/web-console.rhai).
    // It is a port, not the `recweb` service: that definition goes away with
    // web-console, and firewalld rejects a zone naming an unknown service.
    let ember = HOST_OS_ID == "emberos";
    zone += "  <description>Incoming connections are refused, except replies, ssh, DHCPv6 and mDNS"
        + (if ember { " and the web console on TCP 9090" } else { "" }) + ".</description>\n";
    zone += "  <service name=\"ssh\"/>\n  <service name=\"dhcpv6-client\"/>\n  <service name=\"mdns\"/>\n";
    if ember { zone += "  <port protocol=\"tcp\" port=\"9090\"/>\n"; }
    zone += "  <forward/>\n</zone>\n";
    put(tree, "etc/firewalld/zones/public.xml", zone, 0o644);
    enable_service(tree, "firewalld.service", "firewalld");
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
