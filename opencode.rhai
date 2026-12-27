const RECIPE_API = 1;
// opencode v2.6.7 (anomalyco/opencode), Bun-compiled x86_64 Linux CLI, glibc variant (dynamic, glibc <= 2.17).
// Archive SHA-256: the digest GitHub publishes for the release asset (verified against our own download).
// Each tarball holds one file, opencode; inner opencode sha256: glibc e92f7128630d206bd32ae5a8e9adfed106b1c97082ffdc591e742ae6a396d34f,
// musl 40f4e5e71c638291bc07726e48a8c38e175759806e4de9d74795a90cba21081e.
// libc: one source per C library (SOURCES, by libc); Recipe fetches only this system's. The musl build is
// opencode-linux-x64-musl.tar.gz, sha256 18c3cc58bf2b81da9722d435e7af45609d194b3a504dc2cbf5806785176451a6.
// Nothing is compiled. The archive carries no licence file, so LICENSE (MIT) comes from the same pinned upstream tag;
// its SHA-256 was verified against a download on 2026-12-22.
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
    agents: ["opencode"],
    steps: #{
        download: "Downloads the pinned upstream release archive and its licence file, checking every SHA-256.",
        install: "Puts the opencode command in bin and its licence in share/licenses/opencode.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "opencode", version: "2.6.7-1", description: "opencode terminal coding agent" };
const UPSTREAM = #{ github: "anomalyco/opencode", prefix: "v" };

const SOURCES = #{
    glibc: #{
        url: "https://github.com/anomalyco/opencode/releases/download/v2.6.7/opencode-linux-x64.tar.gz",
        sha256: "528ca8f31e1260ac12e3a1898227637fec5254fd0286f0b56dbe740b8ba87217",
        libc: "glibc",
    },
    musl: #{
        url: "https://github.com/anomalyco/opencode/releases/download/v2.6.7/opencode-linux-x64-musl.tar.gz",
        sha256: "18c3cc58bf2b81da9722d435e7af45609d194b3a504dc2cbf5806785176451a6",
        libc: "musl",
    },
    licence: #{
        url: "https://raw.githubusercontent.com/anomalyco/opencode/v2.6.7/LICENSE",
        sha256: "625f0f619133f89bbbb2abe37369613dfa1885eba1e50d02170deb62bb42cb6b",
    },
};

// Each source is an archive holding one file, opencode; the entry of the other C library's source is left out with it.
const FILES = [
    ["glibc/opencode", "bin/opencode", 0o755],
    ["musl/opencode", "bin/opencode", 0o755],
    ["licence",       "share/licenses/opencode/LICENSE"],
];
