const RECIPE_API = 1;
// dev-node: a Recipe group, installed into the system root (`recipe --system install dev-node`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a program set the OS images did not ship before: its packages are the builds the
// base and desktop locks of each OS already hold or add, pinned by SHA-256.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: dev-node.pins beside this file (the pinned packages and
// the group's version), written by `cargo xtask base groups levitate` (glibc:
// Fedora RPMs) and `cargo xtask base groups acorn` (musl: Alpine APKs) from the
// seeds below. A package more than one group needs belongs to desktop-libs.
//
// An optional runtime: the newest Node.js major each system's repositories carry
// (checked 2026-12-14), with node, npm and npx on the PATH under their plain
// names. It is not the `node` build-only toolchain of the catalog plan.
// - LevitateOS: Fedora 45 ships versioned streams, nodejs22, nodejs24 and
//   nodejs26 (26.12.1), besides the unversioned nodejs (22). nodejs26 installs
//   /usr/bin/node-26; its -bin subpackage owns the plain /usr/bin/node and the
//   -npm-bin one /usr/bin/npm and /usr/bin/npx (in Fedora these are the
//   alternatives-managed names, here the files the packages ship).
// - AcornOS: Alpine v3.25 `nodejs` is 26.15 (main), `npm` comes from community.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "system",
    category: "development",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "acornos"],
    details: "Node.js, the newest major the system's repositories carry (26), with node, npm and npx on the PATH. Packages npm installs that compile native addons need the dev-c group.",
    homepage: "https://nodejs.org",
    license: "MIT AND ISC AND Artistic-2.0 AND BSD-3-Clause AND Apache-2.0 AND Unicode-3.0",
    adds: #{ programs: ["node", "npm", "npx"], menu: [] },
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "dev-node", description: "Node.js with npm and npx" };   // version: dev-node.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine v3.25).
const PACKAGES = #{
    glibc: ["nodejs26", "nodejs26-bin", "nodejs26-npm", "nodejs26-npm-bin"],
    musl:  ["nodejs", "npm"],
};

let deps = ["desktop-libs"];
