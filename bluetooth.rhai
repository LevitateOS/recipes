const RECIPE_API = 1;
// bluetooth: a Recipe group, installed into the system root (`recipe --system install bluetooth`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a share of the packages the OS images shipped burned in until now: the same
// builds, pinned to the base and desktop locks of each OS.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: bluetooth.pins beside this file (the pinned packages and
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
    details: "BlueZ and the desktop's Bluetooth settings and applet (BlueDevil on LevitateOS, Blueman on AcornOS).",
    homepage: "https://www.bluez.org",
    license: "GPL-2.0-or-later AND LGPL-2.1-or-later",
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "bluetooth", description: "Bluetooth" };   // version: bluetooth.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine 3.25).
// pipewire-spa-bluez is PipeWire's BlueZ 5 plug-in: without it PipeWire (the
// audio group) cannot play through a Bluetooth headset. Alpine splits it out
// of pipewire; Fedora carries the same plug-in in pipewire-libs, which
// desktop-libs already installs, so only musl seeds it here.
// bluez-obexd sends and receives files (Blueman's); D-Bus starts it on demand.
const PACKAGES = #{
    glibc: ["bluez", "bluedevil"],
    musl:  ["bluez", "blueman", "pipewire-spa-bluez", "bluez-obexd"],
};

let deps = ["desktop-libs", "audio", "network"];

fn configure(tree) {
    // org.bluez.service names SystemdService=dbus-org.bluez.service, which
    // exists only as the Alias in bluetooth.service's [Install]. Its WantedBy
    // is bluetooth.target, which systemd reaches only when a Bluetooth adapter
    // shows up: bluetoothd then starts at boot on a computer that has one, and
    // not at all on one that has none. On demand alone (D-Bus activation) it
    // started only when the desktop asked, after the login, so a Bluetooth
    // keyboard or mouse did nothing on the login screen. The OpenRC service on
    // AcornOS starts at boot.
    if PACKAGE_FORMAT == "rpm" {
        enable_dbus_alias(tree, "bluetooth.service");
        put_link(tree, "etc/systemd/system/bluetooth.target.wants/bluetooth.service", "/usr/lib/systemd/system/bluetooth.service");
    } else {
        enable_service(tree, "", "bluetooth");
        // Always, not only when an adapter is there: one that is slow to load
        // its firmware, or is plugged in later, has to work too, and OpenRC
        // starts nothing when a device comes.
        put(tree, "etc/conf.d/bluetooth", "rc_after=\"reclogin\"\n", 0o644);
    }
    // A headset's or car's buttons and display work with the media player of
    // the session through this user service (systemd preset on rpm, LXQt
    // autostart entry on apk/musl).
    if PACKAGE_FORMAT == "rpm" {
        // File transfer (obexd) ends at once for an account without a session
        // at the screen, such as one over SSH. Systemd's user bus gives up
        // after five tries, but a private bus (dbus-run-session) starts Exec
        // itself, and Plasma's Bluetooth module asks again without end: over
        // 200 starts a second, each logged. So only the unit starts it.
        let obex = "usr/share/dbus-1/services/org.bluez.obex.service";
        let start = "\nExec=/usr/libexec/bluetooth/obexd\n";
        let text = tree_text(tree, obex);
        if !text.contains(start) || !text.contains("\nSystemdService=") { throw "bluetooth: " + obex + " changed; check that only its unit starts obexd"; }
        put(tree, obex, text.replace(start, "\nExec=/bin/false\n"), 0o644);
        tree_text(tree, "usr/lib/systemd/user/mpris-proxy.service");
        put_link(tree, "etc/systemd/user/default.target.wants/mpris-proxy.service", "/usr/lib/systemd/user/mpris-proxy.service");
    } else if exists(join_path(tree, "usr/bin/mpris-proxy")) {
        put(tree, "etc/xdg/autostart/mpris-proxy.desktop",
            "[Desktop Entry]\nType=Application\nName=Bluetooth media buttons\n" +
            "TryExec=/usr/bin/mpris-proxy\nExec=/usr/bin/mpris-proxy\n" +
            "OnlyShowIn=LXQt;\n", 0o644);
    }
}
