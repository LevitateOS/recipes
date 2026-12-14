const RECIPE_API = 1;
// web-console: recweb, the web console of EmberOS, as a Recipe group installed
// into the system root (`recipe --system install web-console`) with a receipt,
// so it can be removed or replaced like any other group. Removed, the machine
// keeps its text logins and ssh; port 9090 stays open in the firewall (the
// firewall group opens it on EmberOS) with nothing listening.
//
// It names no packages (no PACKAGES, no pins file), so `cargo xtask base
// groups` leaves it alone, as it leaves login-screen.
//
// libc is glibc because EmberOS is a glibc system (Rocky Linux); recweb itself
// is one static musl program that links no C library of the system, so the
// same archive would run on musl. Only EmberOS ships it, so only glibc is
// listed.
//
// The program and its files are the LevitateOS/prebuilt release
// `tools-<key16>` that `prebuilt publish tools recweb` makes from tools/recweb
// (the prebuilt family `tools`, archive `tools-recweb.tar.gz`). The archive
// holds, flat at its root: recweb, THIRD-PARTY-LICENSES.txt, LICENSE-MIT,
// LICENSE-APACHE, recweb.service, recweb.socket, recweb.sysusers and
// recweb.firewalld.xml (the last four are tools/recweb/data). The key changes
// with the program, the notice or any of those files; when it does, a new
// archive is published and the SOURCES below must be moved to its key and
// SHA-256 by hand: nothing generates them.
//
// The key and SHA-256 below are placeholders: the archive is not published yet.
// `cargo xtask prebuilt publish tools recweb` publishes it; the real key (the
// release tag is `tools-<key16>`) and the archive's SHA-256 are then written
// into SOURCES.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["github.com:443", "release-assets.githubusercontent.com:443", "objects.githubusercontent.com:443"],
    // One stripped static program with a TLS stack, the notice and five small
    // files; rounded up generously because the archive is not measured yet.
    network_max_bytes: 16777216,
    timeout_secs: 1800,
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["glibc"],
    systems: ["emberos"],
    details: "recweb, the web console of EmberOS: software, the two roots, releases, services, logs, disks, network and a terminal, in a browser on port 9090. It is started by its socket on the first connection and stops again when idle, and runs as its own account recweb. Removing it leaves the system as it is without a web console.",
    homepage: "https://github.com/LevitateOS/recweb",
    license: "(MIT OR Apache-2.0) AND OFL-1.1 AND MIT",
    steps: #{
        download: "Downloads the pinned prebuilt archive and checks its SHA-256.",
        build: "Unpacks it and keeps the program, its service and socket units, its account, its firewalld service definition and the licences.",
        install: "Publishes the system tree for Recipe to write into the system root, with a receipt, and enables the socket at boot.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "web-console", version: "2026.12.14", description: "recweb, the web console" };

// recweb is static and its helpers (recipe, recab, recupdate) are in the base.
// It does not depend on the firewall group, so either can be removed alone.
let deps = [];

// The archive is the tools family's: files directly at its root, nothing to strip.
const SOURCES = #{
    glibc: #{
        url: "https://github.com/LevitateOS/prebuilt/releases/download/tools-0000000000000000/tools-recweb.tar.gz",
        sha256: "0000000000000000000000000000000000000000000000000000000000000000",
        strip: false,
        libc: "glibc",
    },
};

// The account recweb runs as: no rights, no shell, a home that holds its
// certificate and private key. The tree's usr/lib/sysusers.d/recweb.conf makes
// it too (Recipe reads a change's own sysusers.d); a line made twice is made
// once. Same line as tools/recweb/data/recweb.sysusers.
const ACCOUNTS = #{
    glibc: [
        "u recweb - 'recweb server web console' /var/lib/recweb /usr/sbin/nologin",
    ],
};

// [name in the archive, path in the system tree, mode].
const PLACED = [
    ["recweb", "usr/bin/recweb", 0o755],
    ["recweb.service", "usr/lib/systemd/system/recweb.service", 0o644],
    ["recweb.socket", "usr/lib/systemd/system/recweb.socket", 0o644],
    ["recweb.sysusers", "usr/lib/sysusers.d/recweb.conf", 0o644],
    ["recweb.firewalld.xml", "usr/lib/firewalld/services/recweb.xml", 0o644],
    ["LICENSE-MIT", "usr/share/licenses/web-console/LICENSE-MIT", 0o644],
    ["LICENSE-APACHE", "usr/share/licenses/web-console/LICENSE-APACHE", 0o644],
    ["THIRD-PARTY-LICENSES.txt", "usr/share/licenses/web-console/THIRD-PARTY-LICENSES.txt", 0o644],
];

fn build(src, out) {
    for file in PLACED {
        let from = join_path(src.glibc, file[0]);
        if !is_file(from) { throw "the prebuilt web console lacks " + file[0]; }
        let dest = join_path(out, file[1]);
        mkdir(dirname(dest));
        copy_file(from, dest);
        target_mode(out, file[1], file[2]);
    }
    // Socket-activated: the first connection on 9090 starts recweb.service,
    // which is not enabled itself. The link is under /etc, where `systemctl
    // enable` and `disable` make and remove theirs (as enable_service and
    // login-screen do), so the operator can disable the socket.
    if !read_file(join_path(out, "usr/lib/systemd/system/recweb.socket")).contains("WantedBy=sockets.target") {
        throw "web-console: /usr/lib/systemd/system/recweb.socket no longer names sockets.target in WantedBy";
    }
    put_link(out, "etc/systemd/system/sockets.target.wants/recweb.socket", "/usr/lib/systemd/system/recweb.socket");
}
