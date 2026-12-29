const RECIPE_API = 1;
// dev-c: a Recipe group, installed into the system root (`recipe --system install dev-c`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a program set the OS images did not ship before: its packages are the builds the
// base and desktop locks of each OS already hold or add, pinned by SHA-256.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: dev-c.pins beside this file (the pinned packages and
// the group's version), written by `cargo xtask base groups levitate` (glibc:
// Fedora RPMs), `cargo xtask base groups acorn` (musl: Alpine APKs) and
// `cargo xtask base groups ember` (emberos: Rocky Linux RPMs) from the seeds
// below. A package more than one group needs belongs to desktop-libs.
//
// An optional system toolchain: the C and C++ compilers, the linker and the
// libc headers on the system PATH, for programs people build by hand. It is
// not the `gxx` recipe, which is a build-only toolchain other recipes name under
// build_deps and which puts nothing on the PATH.
// - LevitateOS and EmberOS: gcc, gcc-c++ (with libstdc++-devel), binutils, glibc-devel,
//   kernel-headers and gdb (Fedora's gdb package is the `gdb`, `gcore` and
//   `pstack` launchers; the debugger itself comes in as gdb-headless).
// - AcornOS: gcc, g++ (with libstdc++-dev), binutils, musl-dev,
//   fortify-headers, linux-headers, and gdb (pkgconf comes with desktop-libs): Alpine's `build-base`
//   without its meta package.
// make comes with `dev-tools`; the `pkg-config` command (pkgconf-pkg-config)
// is in the LevitateOS and EmberOS base already.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443", "dl.rockylinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "system",
    category: "development",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "acornos", "emberos", "bloodloss"],
    details: "A C and C++ toolchain on the system PATH: gcc and g++ (cc, c++), the GNU linker and assembler, the C library headers, pkg-config and the GDB debugger. make comes with dev-tools.",
    homepage: "https://gcc.gnu.org",
    license: "GPL-3.0-or-later AND LGPL-2.1-or-later AND GPL-2.0-or-later AND MIT AND GCC-exception-3.1",
    adds: #{ programs: ["gcc", "g++", "cc", "c++", "ld", "as", "ar", "pkg-config", "gdb"], menu: [] },
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "dev-c", description: "C and C++ compilers, linker and libc headers" };   // version: dev-c.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45) and EmberOS (Rocky Linux 10, the same names).
// musl: AcornOS (Alpine v3.25).
const PACKAGES = #{
    glibc: ["gcc", "gcc-c++", "binutils", "glibc-devel", "kernel-headers", "gdb"],
    musl:  ["gcc", "g++", "binutils", "musl-dev", "fortify-headers", "linux-headers", "gdb"],
};

let deps = ["dev-tools", "desktop-libs"];

// Fedora's binutils package ships /usr/bin/ld as the deprecated gold linker
// and its script makes it an alternatives link to ld.bfd; Recipe does not run
// scripts, and rustc warns about gold (it has known bugs with Rust). Name the
// default linker ld.bfd as the distribution's alternatives setting does.
fn configure(tree) {
    if is_file(join_path(tree, "usr/bin/ld.bfd")) {
        put_link(tree, "usr/bin/ld", "ld.bfd");
    }
}
