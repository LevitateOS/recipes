const RECIPE_API = 1;
// opencode v2.6.0 (anomalyco/opencode), Bun-compiled x86_64 Linux CLI, glibc variant (dynamic, glibc <= 2.17).
// Archive SHA-256: the digest GitHub publishes for the release asset (verified against our own download).
// Each tarball holds one file, opencode; inner opencode sha256: glibc ec9508cf530fc83a9b438eac6e2ce150f8684b557a52c94fa5ee535b4baf26b7,
// musl ad2ff7c7f11b2e9e45ca66bb1d4d214298482ee9dd5198ce5185ed6228269361.
// libc: one source per C library (SOURCES, by libc); Recipe fetches only this system's. The musl build is
// opencode-linux-x64-musl.tar.gz, sha256 aaccf0335b2a22d6815aafcd968c0f59d611e132b6908e047490fc66e1ba4b0f.
// Nothing is compiled. The archive carries no licence file, so LICENSE (MIT) comes from the same pinned upstream tag;
// its SHA-256 was computed from a download on 2026-12-17.
const NEEDS = #{
    outputs: #{ "package": "directory" },
    network: ["github.com:443", "release-assets.githubusercontent.com:443", "raw.githubusercontent.com:443"],
    network_max_bytes: 157286400,
    timeout_secs: 3600,
};

const ABOUT = #{
    kind: "tool",
    category: "development",
    libc: ["glibc", "musl"],
    details: "Runs the opencode coding agent in the terminal, with the model provider of your choice. Needs network access to that provider, and fetches a model catalogue and may download language servers. Upstream can update itself; Recipe manages updates here, so set \"update\": \"disable\" in opencode's global config. This recipe does not write user configuration. The build matches the system's C library: glibc on LevitateOS, musl on AcornOS.",
    homepage: "https://opencode.ai",
    license: "MIT",
    adds: #{ programs: ["opencode"], menu: [] },
    steps: #{
        download: "Downloads the pinned upstream release archive and its licence file, checking every SHA-256.",
        install: "Puts the opencode command in bin and its licence in share/licenses/opencode.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "opencode", version: "2.6.0-1", description: "opencode terminal coding agent" };
const UPSTREAM = #{ github: "anomalyco/opencode", prefix: "v" };

const SOURCES = #{
    glibc: #{
        url: "https://github.com/anomalyco/opencode/releases/download/v2.6.0/opencode-linux-x64.tar.gz",
        sha256: "140fc95561a32f527cd2508b5e4929df080c218d49865e8b87e11676e0d54541",
        libc: "glibc",
    },
    musl: #{
        url: "https://github.com/anomalyco/opencode/releases/download/v2.6.0/opencode-linux-x64-musl.tar.gz",
        sha256: "aaccf0335b2a22d6815aafcd968c0f59d611e132b6908e047490fc66e1ba4b0f",
        libc: "musl",
    },
    licence: #{
        url: "https://raw.githubusercontent.com/anomalyco/opencode/v2.6.0/LICENSE",
        sha256: "625f0f619133f89bbbb2abe37369613dfa1885eba1e50d02170deb62bb42cb6b",
    },
};

// Each source is an archive holding one file, opencode; the entry of the other C library's source is left out with it.
const FILES = [
    ["glibc/opencode", "bin/opencode", 0o755],
    ["musl/opencode", "bin/opencode", 0o755],
    ["licence",       "share/licenses/opencode/LICENSE"],
];
