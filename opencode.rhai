const RECIPE_API = 1;
// opencode v2.6.4 (anomalyco/opencode), Bun-compiled x86_64 Linux CLI, glibc variant (dynamic, glibc <= 2.17).
// Archive SHA-256: the digest GitHub publishes for the release asset (verified against our own download).
// Each tarball holds one file, opencode; inner opencode sha256: glibc 8d9d02c4bc679046fe5bf91b9f6a073b35f6a0993da8d37f72b330208cb5be77,
// musl 709bc8042c3b452b9527bb7b768df50c60b32207755f869daeb398af30a96a03.
// libc: one source per C library (SOURCES, by libc); Recipe fetches only this system's. The musl build is
// opencode-linux-x64-musl.tar.gz, sha256 44dce88b7c3c451a78b082c430b2a554fa3abcd55df67f09fb0c3a0f45fda401.
// Nothing is compiled. The archive carries no licence file, so LICENSE (MIT) comes from the same pinned upstream tag;
// its SHA-256 was computed from a download on 2026-12-18.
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

const PACKAGE = #{ name: "opencode", version: "2.6.4-1", description: "opencode terminal coding agent" };
const UPSTREAM = #{ github: "anomalyco/opencode", prefix: "v" };

const SOURCES = #{
    glibc: #{
        url: "https://github.com/anomalyco/opencode/releases/download/v2.6.4/opencode-linux-x64.tar.gz",
        sha256: "df2551f1e95cb7f2a2582643303693faf09d0cda16689d5f9f7b1ff380bdd170",
        libc: "glibc",
    },
    musl: #{
        url: "https://github.com/anomalyco/opencode/releases/download/v2.6.4/opencode-linux-x64-musl.tar.gz",
        sha256: "44dce88b7c3c451a78b082c430b2a554fa3abcd55df67f09fb0c3a0f45fda401",
        libc: "musl",
    },
    licence: #{
        url: "https://raw.githubusercontent.com/anomalyco/opencode/v2.6.4/LICENSE",
        sha256: "625f0f619133f89bbbb2abe37369613dfa1885eba1e50d02170deb62bb42cb6b",
    },
};

// Each source is an archive holding one file, opencode; the entry of the other C library's source is left out with it.
const FILES = [
    ["glibc/opencode", "bin/opencode", 0o755],
    ["musl/opencode", "bin/opencode", 0o755],
    ["licence",       "share/licenses/opencode/LICENSE"],
];
