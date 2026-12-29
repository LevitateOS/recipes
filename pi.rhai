const RECIPE_API = 1;
// pi v1.11.0 (earendil-works/pi, Mario Zechner's coding agent), x86_64 Linux release: a dynamic glibc Bun binary (glibc <= 2.17)
// with the files it reads at run time next to it (package.json, docs, theme, export-html, photon_rs_bg.wasm and
// native/linux/prebuilds/linux-x64/linux-platform-x11.node). Upstream publishes a glibc build only.
// Archive SHA-256: upstream SHA256SUMS at the pinned release, verified against our own download; nothing is compiled.
// Packages may not hold symlinks, so the tree lives whole under lib/pi/ and bin/pi is a small launcher, the same
// pattern go.rhai uses, but finding the package from its own real path (pi is an AI agent, ABOUT.agents, so the
// profile's bin/pi is Recipe's script, which runs this launcher by its path in the package): it sets
// PI_PACKAGE_DIR (documented upstream) and execs lib/pi/pi, whose real path keeps the binary beside its assets.
// The archive carries no licence file, so LICENSE (MIT) comes from the same pinned upstream tag; its SHA-256 was
// computed from a download on 2026-12-22.
const NEEDS = #{
    outputs: #{ "package": "directory" },
    network: ["github.com:443", "release-assets.githubusercontent.com:443", "raw.githubusercontent.com:443"],
    network_max_bytes: 62914560,
    timeout_secs: 3600,
};

const ABOUT = #{
    kind: "tool",
    category: "development",
    libc: ["glibc"],
    details: "Runs pi, a minimal terminal coding agent, with the model provider of your choice. Needs network access to that provider. pi checks for newer versions and can update itself; Recipe manages updates here, so set PI_SKIP_VERSION_CHECK=1 in your environment. This recipe does not change user environment. Its build is linked against glibc, as LevitateOS has; upstream publishes a glibc build only.",
    homepage: "https://pi.dev",
    license: "MIT",
    adds: #{ programs: ["pi"], menu: [] },
    agents: ["pi"],
    steps: #{
        download: "Downloads the pinned upstream release archive and its licence file, checking the archive against upstream's SHA256SUMS and every SHA-256.",
        build: "Writes the launcher bin/pi; nothing is compiled.",
        install: "Puts the program and its support files under lib/pi, the launcher in bin and the licence in share/licenses/pi.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "pi", version: "1.12.0-1", description: "pi terminal coding agent" };
const UPSTREAM = #{ github: "earendil-works/pi", prefix: "v" };

const SOURCES = #{
    release: #{
        url: "https://github.com/earendil-works/pi/releases/download/v1.12.0/pi-linux-x64.tar.gz",
        sha256: "993e539ef8b49a0b90e6ea2bf343521af1f340917e4bbeef66c30b71711a0966",
    },
    licence: #{
        url: "https://raw.githubusercontent.com/earendil-works/pi/v1.12.0/LICENSE",
        sha256: "4780a6e9d4b2213784027092b8f305d49059728495fab1ddb93f3c6fb8b283c7",
    },
};

// Everything in the release (its top folder pi/ is left out) under lib/pi;
// the program itself executable; the licence beside the other licences.
const FILES = [
    ["release/",   "lib/pi/"],
    ["release/pi", "lib/pi/pi", 0o755],
    ["licence",    "share/licenses/pi/LICENSE"],
];

const LAUNCHER = `#!/bin/sh
set -eu
tool_root=$(CDPATH= cd -- "$(dirname -- "$(readlink -f -- "$0")")/.." && pwd)
export PI_PACKAGE_DIR="$tool_root/lib/pi"
exec "$PI_PACKAGE_DIR/pi" "$@"
`;

fn build(src, out) {
    let launcher = join_path(out, "bin/pi");
    mkdir(dirname(launcher));
    write_file(launcher, LAUNCHER);
    chmod(launcher, 0o755);
}
