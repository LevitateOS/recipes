const RECIPE_API = 1;
// opencode v2.6.3 (anomalyco/opencode), Bun-compiled x86_64 Linux CLI, glibc variant (dynamic, glibc <= 2.17).
// Archive SHA-256: the digest GitHub publishes for the release asset (verified against our own download).
// Each tarball holds one file, opencode; inner opencode sha256: glibc ad17f7241abb4b8d564e5fd8e494568262d9dc4690054047b572019dae4f302d,
// musl da8df0f15b341f13762a692d19c031893391ee7e635f33b9e84d1d6d5d0d4508.
// libc: one source per C library (SOURCES, by libc); Recipe fetches only this system's. The musl build is
// opencode-linux-x64-musl.tar.gz, sha256 eb871953468255dec1ea0af15ea03a1f99d23aa0692504a3b1a4d44de66663bb.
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

const PACKAGE = #{ name: "opencode", version: "2.6.3-1", description: "opencode terminal coding agent" };
const UPSTREAM = #{ github: "anomalyco/opencode", prefix: "v" };

const SOURCES = #{
    glibc: #{
        url: "https://github.com/anomalyco/opencode/releases/download/v2.6.3/opencode-linux-x64.tar.gz",
        sha256: "26959fd66d96c5d9241d308725a98abfdece1937174198f5a400418b2f4a7d30",
        libc: "glibc",
    },
    musl: #{
        url: "https://github.com/anomalyco/opencode/releases/download/v2.6.3/opencode-linux-x64-musl.tar.gz",
        sha256: "eb871953468255dec1ea0af15ea03a1f99d23aa0692504a3b1a4d44de66663bb",
        libc: "musl",
    },
    licence: #{
        url: "https://raw.githubusercontent.com/anomalyco/opencode/v2.6.3/LICENSE",
        sha256: "625f0f619133f89bbbb2abe37369613dfa1885eba1e50d02170deb62bb42cb6b",
    },
};

// Each source is an archive holding one file, opencode; the entry of the other C library's source is left out with it.
const FILES = [
    ["glibc/opencode", "bin/opencode", 0o755],
    ["musl/opencode", "bin/opencode", 0o755],
    ["licence",       "share/licenses/opencode/LICENSE"],
];
