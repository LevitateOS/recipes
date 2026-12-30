const RECIPE_API = 1;
// web-console: recweb, the web console of EmberOS and BLOODLOSS, as a Recipe
// group installed into the system root (`recipe --system install web-console`)
// with a receipt, so it can be removed or replaced like any other group.
// Removed, the machine keeps its text logins and ssh. The firewall leaves port
// 9090 closed; when the console is wanted from another machine, open it with
// `recfirewall change open 9090/tcp --from private --why "Web console"`.
//
// It names no packages (no PACKAGES, no pins file), so `cargo xtask base
// groups` leaves it alone, as it leaves login-screen.
//
// libc is glibc because both EmberOS (Rocky Linux) and BLOODLOSS (Fedora) are
// glibc systems; recweb itself is one static musl program that links no C
// library of the system, so the same archive would run on musl too.
//
// On EmberOS the program and its files are the LevitateOS/prebuilt release
// `tools-<key16>` that `prebuilt publish tools recweb` makes from tools/recweb
// (the prebuilt family `tools`, archive `tools-recweb.tar.gz`); on BLOODLOSS
// they are the release `blood-<key16>` that `prebuilt publish blood web` makes
// from blood/web (the prebuilt family `blood`, archive `blood-web.tar.gz`).
// Both archives hold, flat at their root: recweb, THIRD-PARTY-LICENSES.txt,
// LICENSE-MIT, LICENSE-APACHE, recweb.service, recweb.socket, recweb.sysusers
// and recweb.firewalld.xml (the last four are tools/recweb/data; an archive
// may lack the firewalld file). The key changes with the program, the notice or
// any of those files; when it does, a new archive is published and the SOURCES
// below must be moved to its key and SHA-256 by hand: nothing generates them.
// The build picks the source that matches HOST_OS_ID.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["github.com:443", "release-assets.githubusercontent.com:443", "objects.githubusercontent.com:443"],
    // Two stripped static programs with a TLS stack, their notices and a few
    // small files: the archives are about 2.4 MiB each; 8 MiB leaves room for
    // redirects.
    network_max_bytes: 8388608,
    timeout_secs: 1800,
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["glibc"],
    systems: ["emberos", "bloodloss"],
    details: "recweb, the web console of EmberOS and BLOODLOSS: software, the two roots, releases, services, logs, disks, network and a terminal, in a browser on port 9090. It is started by its socket on the first connection and stops again when idle, and runs as its own account recweb. The firewall keeps port 9090 closed; open it for private addresses to reach the console from another computer. Removing it leaves the system as it is without a web console.",
    homepage: "https://github.com/LevitateOS/recweb",
    license: "(MIT OR Apache-2.0) AND OFL-1.1 AND MIT",
    steps: #{
        download: "Downloads the pinned prebuilt archive and checks its SHA-256.",
        build: "Unpacks it and keeps the program, its service and socket units, its account and the licences.",
        install: "Publishes the system tree for Recipe to write into the system root, with a receipt, and enables the socket at boot.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "web-console", version: "2026.12.30", description: "recweb, the web console" };

// recweb is static and its helpers (recipe, recab, recupdate) are in the base.
// It does not depend on the firewall group, so either can be removed alone.
let deps = [];

// Both archives have their files directly at the root, nothing to strip.
// build chooses tools-recweb on EmberOS and blood-web on BLOODLOSS. The
// BLOODLOSS key is filled in when its prebuilt is published.
const SOURCES = #{
    recweb: #{
        url: "https://github.com/LevitateOS/prebuilt/releases/download/tools-c18bebc852ce8600/tools-recweb.tar.gz",
        sha256: "2899247d9823c110e4bfd7e65744b8164fce9029082790e3b9ea3a627aa17f7b",
        strip: false,
        libc: "glibc",
    },
    web: #{
        url: "https://github.com/LevitateOS/prebuilt/releases/download/blood-0000000000000000/blood-web.tar.gz",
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
    let root = if HOST_OS_ID == "bloodloss" { src.web } else { src.recweb };
    for file in PLACED {
        let from = join_path(root, file[0]);
        if !is_file(from) {
            // firewalld's service `recweb`: placed when the archive holds it.
            if file[0] == "recweb.firewalld.xml" { continue; }
            throw "the prebuilt web console lacks " + file[0];
        }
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
