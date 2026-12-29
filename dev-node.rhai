const RECIPE_API = 1;
// dev-node: a Recipe group, installed into the system root (`recipe --system install dev-node`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a program set the OS images did not ship before: its packages are the builds the
// base and desktop locks of each OS already hold or add, pinned by SHA-256.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: dev-node.pins beside this file (the pinned packages and
// the group's version), written by `cargo xtask base groups levitate` (glibc:
// Fedora RPMs), `cargo xtask base groups acorn` (musl: Alpine APKs) and
// `cargo xtask base groups ember` (emberos: Rocky Linux RPMs) from the seeds
// below. A package more than one group needs belongs to desktop-libs.
//
// An optional runtime: the newest Node.js major each system's repositories carry
// (checked 2026-12-14), with node, npm and npx on the PATH under their plain
// names, and corepack (the package-manager shim for pnpm and yarn; Node 25 and
// later no longer bundle it). It is not the `node` build-only toolchain of the
// catalog plan.
// - LevitateOS: Fedora 45 ships versioned streams, nodejs22, nodejs24 and
//   nodejs26, besides the unversioned nodejs (22). nodejs26 installs
//   /usr/bin/node-26; its -bin subpackage owns the plain /usr/bin/node and the
//   -npm-bin one /usr/bin/npm and /usr/bin/npx (in Fedora these are the
//   alternatives-managed names, here the files the packages ship). Node looks
//   for the data of languages other than English, which Intl needs, in
//   nodejs26-full-i18n.
// - AcornOS: Alpine v3.25 `nodejs` is 26.15 (main), `npm` comes from community.
// - corepack, both systems, from npm's own tarball (SOURCES, pinned by SHA-256)
//   and not from a distribution package (checked 2026-12-15): Alpine v3.25 has
//   no corepack package at all, and Fedora 45's `nodejs-corepack` requires the
//   plain `nodejs` (the 22 stream), which would pull Node 22 in beside
//   nodejs26. corepack is one pure-JavaScript bundle without dependencies; its
//   `engines` take Node 26. It goes to /usr/lib/node_modules/corepack with
//   /usr/bin/corepack linked to its dist/corepack.js, as Fedora's package
//   lays it out. The pnpm and yarn shims appear when someone runs
//   `corepack enable`; nothing of them is installed here.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443", "dl.rockylinux.org:443", "registry.npmjs.org:443"],
    network_max_bytes: 1048576,   // corepack's tarball (115 KB); the pins' bytes are added by Recipe
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "system",
    category: "development",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "acornos", "emberos", "bloodloss"],
    details: "Node.js, the newest major the system's repositories carry (26), with node, npm and npx on the PATH, and corepack (from npm's own tarball) for pnpm and yarn. Packages npm installs that compile native addons need the dev-c group.",
    homepage: "https://nodejs.org",
    license: "MIT AND ISC AND Artistic-2.0 AND BSD-3-Clause AND Apache-2.0 AND Unicode-3.0",
    adds: #{ programs: ["node", "npm", "npx", "corepack"], menu: [] },
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "dev-node", description: "Node.js with npm, npx and corepack" };   // version: dev-node.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine v3.25). emberos: EmberOS
// (Rocky Linux 10, which has no -bin subpackages).
const PACKAGES = #{
    glibc: ["nodejs26", "nodejs26-bin", "nodejs26-full-i18n", "nodejs26-npm", "nodejs26-npm-bin"],
    musl:  ["nodejs", "npm"],
    emberos: ["nodejs26", "nodejs26-full-i18n", "nodejs26-npm"],
};

let deps = ["desktop-libs"];

// corepack 0.37.0 (checked 2026-12-15): engines ^22.22.2 || ^24.15.0 || >=26.0.0.
// The tarball's top folder `package/` is left out of `corepack/`.
const SOURCES = #{
    corepack: #{
        url: "https://registry.npmjs.org/corepack/-/corepack-0.37.0.tgz",
        sha256: "6d6d915f2ff791d251248003ba839842735be525adec278f7058755c51f5ef60",
    },
};

const FILES = [
    ["corepack/dist/",        "usr/lib/node_modules/corepack/dist/"],
    ["corepack/package.json", "usr/lib/node_modules/corepack/package.json"],
    ["corepack/LICENSE.md",   "usr/lib/node_modules/corepack/LICENSE.md"],
];

// Rocky names the programs node-26, npm-26 and npx-26 only; they are linked to
// their plain names here, which Fedora's -bin subpackages ship as files.
fn configure(tree) {
    for name in ["node", "npm", "npx"] {
        if is_file(join_path(tree, "usr/bin/" + name + "-26")) && !exists(join_path(tree, "usr/bin/" + name)) {
            put_link(tree, "usr/bin/" + name, name + "-26");
        }
    }
    put_link(tree, "usr/bin/corepack", "../lib/node_modules/corepack/dist/corepack.js");
}
