const RECIPE_API = 1;
// dev-tools: a Recipe group, installed into the system root (`recipe --system install dev-tools`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a program set the OS images did not ship before: its packages are the builds the
// base and desktop locks of each OS already hold or add, pinned by SHA-256.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: dev-tools.pins beside this file (the pinned packages and
// the group's version), written by `cargo xtask base groups levitate` (glibc:
// Fedora RPMs), `cargo xtask base groups acorn` (musl: Alpine APKs) and
// `cargo xtask base groups ember` (emberos: Rocky Linux RPMs) from the seeds
// below. A package more than one group needs belongs to desktop-libs.
//
// The everyday command-line tools developers and coding agents reach for, in the
// default set of both systems: git, patch, file, rsync, tree, wget, strace, make,
// zip and unzip, xz, zstd and bzip2, lsof, the openssl command, dig, nc and cmake.
// Not a compiler: `dev-c`, `dev-rust` and `dev-node` (optional groups) bring the
// toolchains. The `gxx`, `go`, `python`, `cmake` and `ninja` recipes are another
// thing again: build-only toolchains that other recipes name under build_deps;
// they put nothing on the system PATH. dev-tools is the one that puts the cmake
// program on the PATH, from the distribution's own package (Fedora `cmake`, Alpine
// `cmake`), for people who build projects with it.
// - LevitateOS takes `git-core` (the git program, its helpers and the built-in
//   credential-cache and credential-store helpers) and
//   `git-credential-libsecret`, not Fedora's `git` meta package, which adds the
//   Perl scripts (send-email, svn, cvs, gitweb) and drags in Perl. `wget2-wget`
//   is Fedora's wget (`/usr/bin/wget`, wget2 underneath).
// - git-core, bzip2 and unzip (LevitateOS) are seeds of `desktop-libs`, because
//   Plasma, KWrite and Ark need them as well; this group reaches them through
//   its dependency on desktop-libs (git-core also through the libsecret helper).
// - AcornOS: file, openssl and pkgconf are seeds of `desktop-libs` (the desktop
//   groups need them too), lsof is in the base already; both come with the
//   default set all the same.
// - AcornOS has busybox applets for several of these (patch, wget, unzip, xz,
//   bzip2, nc); the packages here put the GNU/BSD programs agents' scripts
//   expect in front of them.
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
    systems: ["levitateos", "acornos", "emberos", "bloodloss"],
    details: "The everyday command-line tools for developing and for coding agents: git with its credential helpers, patch, file, rsync, tree, wget, strace, make, zip and unzip, xz, zstd and bzip2, lsof, the openssl command, dig, nc and cmake. Compilers and language runtimes are the optional dev-c, dev-rust and dev-node groups.",
    homepage: "https://git-scm.com",
    license: "GPL-2.0-only AND GPL-2.0-or-later AND GPL-3.0-or-later AND BSD-3-Clause AND Info-ZIP AND OpenSSL AND MPL-2.0 AND ISC",
    adds: #{ programs: ["git", "patch", "file", "rsync", "tree", "wget", "strace", "make", "zip", "unzip", "xz", "zstd", "bzip2", "lsof", "openssl", "dig", "nc", "cmake"], menu: [] },
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "dev-tools", description: "Command-line tools for developers and coding agents" };   // version: dev-tools.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine v3.25).
const PACKAGES = #{
    glibc: ["git-credential-libsecret", "patch", "file", "rsync", "tree", "wget2-wget", "strace", "make", "zip", "xz", "zstd", "lsof", "openssl", "bind-utils", "nmap-ncat", "cmake"],
    musl:  ["git", "git-credential-libsecret", "patch", "rsync", "tree", "wget", "strace", "make", "zip", "unzip", "xz", "zstd", "bzip2", "bind-tools", "netcat-openbsd", "cmake"],
    // Rocky Linux 10. git-core, bzip2 and unzip are named here (desktop-libs
    // takes only glib2 there), wget is `wget`, and xz is in the base. No
    // git-credential-libsecret: Rocky's requires the whole `git` package with
    // its Perl scripts, and a headless server runs no secret service for it.
    emberos: ["git-core", "patch", "file", "rsync", "tree", "wget", "strace", "make", "zip", "unzip", "zstd", "bzip2", "lsof", "openssl", "bind-utils", "nmap-ncat", "cmake"],
};

let deps = ["desktop-libs"];

// Fedora installs /usr/bin/nc through `alternatives` in a post-install script,
// which Recipe does not run: nmap-ncat's one program is `ncat`, so `nc` is
// linked to it here, as the script would. Alpine's netcat-openbsd ships nc.
fn configure(tree) {
    if is_file(join_path(tree, "usr/bin/ncat")) && !exists(join_path(tree, "usr/bin/nc")) {
        put_link(tree, "usr/bin/nc", "ncat");
        put_link(tree, "usr/share/man/man1/nc.1.gz", "ncat.1.gz");
    }
    // Rocky's elfutils sets kernel.yama.ptrace_scope to 0. The kernel's own 1 stays, which
    // recagent needs; strace and gdb still work on the programs they start.
    let yama = join_path(tree, "usr/lib/sysctl.d/10-default-yama-scope.conf");
    if exists(yama) { rm(yama); }
    // Rocky's libtirpc (lsof needs it) ships its library in /lib64, which is a link to
    // usr/lib64 on our systems: the files go where the link leads.
    let lib64 = join_path(tree, "lib64");
    if is_dir(lib64) {
        mkdir(join_path(tree, "usr/lib64"));
        for path in glob_list(join_path(lib64, "*")) {
            mv(path, join_path(tree, "usr/lib64/" + basename(path)));
        }
        rm(lib64);
    }
}
