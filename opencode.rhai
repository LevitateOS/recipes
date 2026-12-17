const RECIPE_API = 1;
// opencode v2.6.1 (anomalyco/opencode), Bun-compiled x86_64 Linux CLI, glibc variant (dynamic, glibc <= 2.17).
// Archive SHA-256: the digest GitHub publishes for the release asset (verified against our own download).
// Each tarball holds one file, opencode; inner opencode sha256: glibc 25c545e46011ddbed9db0bd66c6fd5da406548572e51c74e4b918ed1f02761e6,
// musl d6b7a63315ff18f7cb530244d6862066dae060f5cb9d5058536ca1c29cb46985.
// libc: one source per C library (SOURCES, by libc); Recipe fetches only this system's. The musl build is
// opencode-linux-x64-musl.tar.gz, sha256 8315ef2c4f5d62812ad2238b6b82162fb0055fe02e052b46bbc616fa1973c431.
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

const PACKAGE = #{ name: "opencode", version: "2.6.1-1", description: "opencode terminal coding agent" };
const UPSTREAM = #{ github: "anomalyco/opencode", prefix: "v" };

const SOURCES = #{
    glibc: #{
        url: "https://github.com/anomalyco/opencode/releases/download/v2.6.1/opencode-linux-x64.tar.gz",
        sha256: "90802c57ae6c1aab322744314812c9ca4c9aee5ea994d3f79d55d48036e5ea02",
        libc: "glibc",
    },
    musl: #{
        url: "https://github.com/anomalyco/opencode/releases/download/v2.6.1/opencode-linux-x64-musl.tar.gz",
        sha256: "8315ef2c4f5d62812ad2238b6b82162fb0055fe02e052b46bbc616fa1973c431",
        libc: "musl",
    },
    licence: #{
        url: "https://raw.githubusercontent.com/anomalyco/opencode/v2.6.1/LICENSE",
        sha256: "625f0f619133f89bbbb2abe37369613dfa1885eba1e50d02170deb62bb42cb6b",
    },
};

// Each source is an archive holding one file, opencode; the entry of the other C library's source is left out with it.
const FILES = [
    ["glibc/opencode", "bin/opencode", 0o755],
    ["musl/opencode", "bin/opencode", 0o755],
    ["licence",       "share/licenses/opencode/LICENSE"],
];
