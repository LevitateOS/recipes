const RECIPE_API = 1;
// recsecret: our own password store implementing the freedesktop Secret Service
// (org.freedesktop.secrets, draft 0.2), with pam_recsecret.so for login and
// password changes.
//
// Prebuilt URLs and SHA-256 digests in SOURCES await the first published
// `recsecret-<key16>` release (do NOT run `recipe index` until published).
//
// It is AcornOS's password store. LevitateOS keeps passwords in KDE Wallet; its first
// 1.4 release (serial 6) installed recsecret, and there an update leaves the program
// alone, which reads those passwords out, without the files that start it.
//
// Both glibc (LevitateOS) and musl (AcornOS) ship their own prebuilt tree
// because pam_recsecret.so is a shared library linked against the distro's libc
// (on musl compiled with `-C target-feature=-crt-static`).
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["github.com:443", "release-assets.githubusercontent.com:443", "objects.githubusercontent.com:443"],
    network_max_bytes: 16777216,
    timeout_secs: 1800,
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "acornos"],
    details: "recsecret, a password store implementing the freedesktop Secret Service (org.freedesktop.secrets). Logging in opens it automatically with no second password. An AI agent can inspect its explicit state and manage names without reading secrets.",
    homepage: "https://github.com/LevitateOS/recsecret",
    license: "MIT OR Apache-2.0",
    steps: #{
        download: "Downloads the pinned recsecret prebuilt archive for this system's C library and checks its SHA-256.",
        install: "Installs recsecret, pam_recsecret.so, the D-Bus file that starts it (on AcornOS), and licence texts into the system root.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "recsecret", version: "2026.12.30.1", description: "recsecret password store (org.freedesktop.secrets)" };

// libsecret is already shipped by desktop-libs on both glibc and musl.
let deps = ["desktop-libs"];

// Pending first prebuilt publish (`prebuilt publish recsecret <distro>`).
const SOURCES = #{
    glibc: #{
        url: "https://github.com/LevitateOS/prebuilt/releases/download/recsecret-d918f9aba0a34af4/recsecret-levitate.tar.gz",
        sha256: "320a48eeb43be2d28b51bdbf108e1fa60305c3bcdd727363caf0ddaec4fccf92",
        strip: false,
        libc: "glibc",
    },
    musl: #{
        url: "https://github.com/LevitateOS/prebuilt/releases/download/recsecret-a9c445a8e4ac7266/recsecret-acorn.tar.gz",
        sha256: "6de7cbd0474416d6dcb5cbfebb12c88ba6630b9886309d2d0d48c4ef4763395b",
        strip: false,
        libc: "musl",
    },
};

fn build(src, out) {
    let prebuilt = if HOST_LIBC == "glibc" { src.glibc } else { src.musl };
    let pam_dir = if HOST_LIBC == "glibc" { "usr/lib64/security" } else { "usr/lib/security" };
    let files = [
        ["usr/bin/recsecret", 0o755],
        [pam_dir + "/pam_recsecret.so", 0o755],
        ["usr/share/licenses/recsecret/LICENSE-MIT", 0o644],
        ["usr/share/licenses/recsecret/LICENSE-APACHE", 0o644],
        ["usr/share/licenses/recsecret/THIRD-PARTY-LICENSES.txt", 0o644],
    ];
    if HOST_LIBC != "glibc" {
        files.push(["usr/share/dbus-1/services/org.freedesktop.secrets.service", 0o644]);
    }
    for file in files {
        let from = join_path(prebuilt, file[0]);
        if !is_file(from) { throw "the prebuilt recsecret lacks /" + file[0]; }
        let dest = join_path(out, file[0]);
        mkdir(dirname(dest));
        copy_file(from, dest);
        target_mode(out, file[0], file[1]);
    }
}
