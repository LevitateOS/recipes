const RECIPE_API = 1;
// dev-rust: a Recipe group, installed into the system root (`recipe --system install dev-rust`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a program set the OS images did not ship before: its packages are the builds the
// base and desktop locks of each OS already hold or add, pinned by SHA-256.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: dev-rust.pins beside this file (the pinned packages and
// the group's version), written by `cargo xtask base groups levitate` (glibc:
// Fedora RPMs), `cargo xtask base groups acorn` (musl: Alpine APKs) and
// `cargo xtask base groups ember` (emberos: Rocky Linux RPMs) from the seeds
// below. A package more than one group needs belongs to desktop-libs.
//
// An optional system toolchain: rustc, cargo, rustfmt and clippy on the system
// PATH. It depends on `dev-c`: rustc links through the C compiler. The `rust`
// build-only toolchain in the catalog plan is another thing; this puts the
// programs on the PATH.
// - LevitateOS and EmberOS: the distribution's rust (rustc and the standard
//   library), cargo, rustfmt and clippy.
// - AcornOS: Alpine's rust, cargo, rustfmt and rust-clippy (musl target).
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
    details: "The Rust toolchain on the system PATH: rustc, cargo, rustfmt and clippy. It brings the C toolchain from dev-c, which rustc links through.",
    homepage: "https://www.rust-lang.org",
    license: "MIT OR Apache-2.0",
    adds: #{ programs: ["rustc", "cargo", "rustfmt", "cargo-fmt", "cargo-clippy", "clippy-driver", "rustdoc"], menu: [] },
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "dev-rust", description: "Rust compiler, cargo, rustfmt and clippy" };   // version: dev-rust.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45) and EmberOS (Rocky Linux 10, the same names).
// musl: AcornOS (Alpine v3.25).
const PACKAGES = #{
    glibc: ["rust", "cargo", "rustfmt", "clippy"],
    musl:  ["rust", "cargo", "rustfmt", "rust-clippy"],
};

let deps = ["dev-c", "desktop-libs"];
