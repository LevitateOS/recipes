const RECIPE_API = 1;
// Upstream's static x86_64 Linux musl release works on both OS variants. The
// archive's SHA-256 is published with the release. No compiler is involved.
const NEEDS = #{
    outputs: #{ "package": "directory" },
    network: ["github.com:443", "release-assets.githubusercontent.com:443"],
    network_max_bytes: 8388608,
    timeout_secs: 300,
};

// What a front end shows about this recipe: the author's words. Nothing here
// is enforced; NEEDS is.
const ABOUT = #{
    kind: "tool",
    category: "utilities",
    details: "Searches the files under a folder for a text pattern, fast. It skips what .gitignore hides, and binary files, unless told otherwise.",
    homepage: "https://github.com/BurntSushi/ripgrep",
    license: "MIT OR Unlicense",
    adds: #{ programs: ["rg"], menu: [] },
    steps: #{
        download: "Downloads upstream's static release archive and checks it against the digest published with the release.",
        install: "Puts rg, its manual page and its licences in place; nothing is compiled.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "ripgrep", version: "16.0.0", description: "Fast recursive text search with rg" };
const UPSTREAM = #{ github: "BurntSushi/ripgrep" };

const SOURCES = #{
    release: #{
        url: "https://github.com/BurntSushi/ripgrep/releases/download/16.0.0/ripgrep-16.0.0-x86_64-unknown-linux-musl.tar.gz",
        sha256: "54268ab4643c00a290a29b0086066d64b3f56236dd805ec64629a86f9bd29fd0",
    },
};

// One source: paths are inside it; its single top folder is left out.
const FILES = [
    ["rg",          "bin/rg", 0o755],
    ["doc/rg.1",    "share/man/man1/rg.1"],
    ["COPYING",     "share/licenses/ripgrep/COPYING"],
    ["LICENSE-MIT", "share/licenses/ripgrep/LICENSE-MIT"],
    ["UNLICENSE",   "share/licenses/ripgrep/UNLICENSE"],
];
