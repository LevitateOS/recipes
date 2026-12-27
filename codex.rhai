const RECIPE_API = 1;
// OpenAI Codex CLI rust-v0.180.0, static-pie musl x86_64 release: runs on both the glibc and musl OS variants.
// Archive SHA-256: the digest GitHub publishes for the release asset (verified against our own download).
// The tarball holds one file, codex-x86_64-unknown-linux-musl; its digest below was computed from the verified archive.
// file(1) checked: ELF 64-bit PIE, static-pie linked. Nothing is compiled.
// The archive carries no licence file, so LICENSE (Apache-2.0) and NOTICE come from the same pinned upstream tag;
// their SHA-256 values were computed from downloads on 2026-12-23.
const NEEDS = #{
    outputs: #{ "package": "directory" },
    network: ["github.com:443", "release-assets.githubusercontent.com:443", "raw.githubusercontent.com:443"],
    network_max_bytes: 167772160,
    timeout_secs: 3600,
};

const ABOUT = #{
    kind: "tool",
    category: "development",
    details: "Runs OpenAI's Codex coding agent in the terminal: it reads and edits the files of a project and runs commands on request. It needs an OpenAI or ChatGPT account and network access to OpenAI. Upstream can check for a newer release at startup; Recipe manages updates here, so set check_for_update_on_startup = false in ~/.codex/config.toml. This recipe does not write user configuration.",
    homepage: "https://github.com/openai/codex",
    license: "Apache-2.0",
    adds: #{ programs: ["codex"], menu: [] },
    agents: ["codex"],
    steps: #{
        download: "Downloads the pinned upstream musl release archive and its licence and notice files, checking every SHA-256.",
        install: "Puts the codex command in bin and its licence and notice in share/licenses/codex.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "codex", version: "0.180.0-1", description: "OpenAI Codex terminal coding agent" };
const UPSTREAM = #{ github: "openai/codex", prefix: "rust-v" };

const SOURCES = #{
    release: #{
        url: "https://github.com/openai/codex/releases/download/rust-v0.180.0/codex-x86_64-unknown-linux-musl.tar.gz",
        sha256: "5e71d014a798f154f0bf569f7b3b580b6506ddc3981fadbe8c7947c9bb8ea008",
    },
    licence: #{
        url: "https://raw.githubusercontent.com/openai/codex/rust-v0.180.0/LICENSE",
        sha256: "d17f227e4df5da1600391338865ce0f3055211760a36688f816941d58232d8dc",
    },
    notice: #{
        url: "https://raw.githubusercontent.com/openai/codex/rust-v0.180.0/NOTICE",
        sha256: "9d71575ecfd9a843fc1677b0efb08053c6ba9fd686a0de1a6f5382fd3c220915",
    },
};

// The release archive holds one file; the licence and notice are single files.
const FILES = [
    ["release/codex-x86_64-unknown-linux-musl", "bin/codex", 0o755],
    ["licence",                                 "share/licenses/codex/LICENSE"],
    ["notice",                                  "share/licenses/codex/NOTICE"],
];
