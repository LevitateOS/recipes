const RECIPE_API = 1;
// firefox-codecs: H.264, HEVC and AAC in Firefox, for one account
// (`recipe install firefox-codecs`): no root, no other root, no restart of the
// computer. Only Firefox must be closed and opened again.
//
// `codecs` gives the same library to every program, and so goes into the system
// root: on a computer with two roots it works only after a start into the
// other one. Web video is what most people miss, and Firefox only needs to find
// the library. So this recipe keeps it in its own folder, lib/, and brings a
// `firefox` command that names that folder and starts the system's Firefox. An
// account's own commands come before those in /usr/bin, and the menu entry says
// `Exec=firefox`, so the menu and links from other programs use it too.
//
// The packages are those of `codecs` (codecs.rhai says where each comes from),
// always the same builds: `cargo xtask` renews both, and
// generators/check-upstream-signatures.py checks both. Nothing of it is
// mirrored or redistributed by LevitateOS.
//
// Firefox looks for libavcodec by its soname, newest first. When a system
// release has a newer one (libavcodec.so.64), Firefox takes that and this one
// does nothing until it is renewed. With `codecs` installed as well, this one
// is used, to the same effect.
const NEEDS = #{
    outputs: #{ "package": "directory" },
    network: ["download1.rpmfusion.org:443", "dl.fedoraproject.org:443"],
    network_max_bytes: 12582912,
    timeout_secs: 600,
};

const ABOUT = #{
    kind: "app",
    category: "media",
    libc: ["glibc"],
    systems: ["levitateos", "bloodloss"],
    details: "Makes H.264, HEVC (H.265) and AAC play in Firefox, for your account: the video of X and many other sites. It works at once, without a restart of the computer: close Firefox and open it again. It needs the system's Firefox and adds the full FFmpeg codec library for it alone; for video players and the thumbnails in the file manager, install `codecs` for the whole computer. This does not add hardware decoding. The system's own FFmpeg leaves these formats out because they are covered by patents in some countries; whether to install them is your choice, and you are responsible for it where you live. It is RPM Fusion's libavcodec-freeworld with the libraries it needs (x264, x265, vvenc, and numactl-libs from Fedora), fetched by this recipe from RPM Fusion and Fedora; LevitateOS does not redistribute it. AcornOS (musl) already ships the full codecs.",
    homepage: "https://rpmfusion.org",
    license: "GPL-3.0-or-later AND GPL-2.0-or-later AND Khronos AND BSD-3-Clause AND BSD-3-Clause-Clear AND LGPL-2.1-only AND GPL-2.0-only",
    adds: #{ programs: ["firefox"], menu: [] },
    steps: #{
        download: "Downloads RPM Fusion's pinned libavcodec-freeworld, x264-libs, x265-libs and vvenc-libs packages from download1.rpmfusion.org and Fedora's numactl-libs from dl.fedoraproject.org, and checks their SHA-256 values.",
        build: "Takes the libraries and licences out of the packages, without running their scripts, and writes the `firefox` command that uses them.",
        install: "Puts them in your own software; your next start of Firefox uses them.",
    },
    keeps: ["Your Firefox profile"],
};

const PACKAGE = #{ name: "firefox-codecs", version: "9.0.3-1.fc45", description: "H.264, HEVC and AAC video in Firefox, for your account" };

// RPM Fusion free's packages for x86_64 (glibc only, like the system).
const SOURCES = #{
    freeworld: #{
        url: "https://download1.rpmfusion.org/free/fedora/updates/45/x86_64/l/libavcodec-freeworld-9.0.3-1.fc45.x86_64.rpm",
        sha256: "cd33aee7b669328ca1a2bf0a6d78a400402c32c10b8846bed06b0d6fecbd0c4f",
        format: "rpm",
        strip: false,
        libc: "glibc",
    },
    x264: #{
        url: "https://download1.rpmfusion.org/free/fedora/releases/45/Everything/x86_64/os/Packages/x/x264-libs-0.165-10.20250608gitb35605ac.fc45.x86_64.rpm",
        sha256: "d8e5e8b6893a38744320890ed9a4ffe4419d1dbf9c47b7947dfe2a7b9775d1cc",
        format: "rpm",
        strip: false,
        libc: "glibc",
    },
    x265: #{
        url: "https://download1.rpmfusion.org/free/fedora/releases/45/Everything/x86_64/os/Packages/x/x265-libs-4.3-1.fc45.x86_64.rpm",
        sha256: "8435ccd1e54ee6acd9dff4ba8042fa849e2a499133b9120867a002314aae7194",
        format: "rpm",
        strip: false,
        libc: "glibc",
    },
    vvenc: #{
        url: "https://download1.rpmfusion.org/free/fedora/releases/45/Everything/x86_64/os/Packages/v/vvenc-libs-1.14.0-1.fc45.x86_64.rpm",
        sha256: "12cfcbcb540fad6c45296011911046a0369671e31f280bea602ee52addb71276",
        format: "rpm",
        strip: false,
        libc: "glibc",
    },
    // Fedora's own package: x265 needs it.
    numactl: #{
        url: "https://dl.fedoraproject.org/pub/fedora/linux/releases/45/Everything/x86_64/os/Packages/n/numactl-libs-2.0.19-5.fc45.x86_64.rpm",
        sha256: "42169a52b79a9342ee2038cb4c8b09a9d8c459f609edb192dda41a9d689c7390",
        format: "rpm",
        strip: false,
        libc: "glibc",
    },
};

const FILES = [
    ["x264/usr/share/doc/x264/COPYING", "share/licenses/x264-libs/COPYING"],
    ["x265/usr/share/licenses/",     "share/licenses/"],
    ["vvenc/usr/share/licenses/",    "share/licenses/"],
];

const LAUNCHER = `#!/usr/bin/sh
# The system's Firefox, with the full FFmpeg library of the recipe firefox-codecs.
lib=$(dirname "$(dirname "$(readlink -f "$0")")")/lib
[ -z "$LD_LIBRARY_PATH" ] || lib=$lib:$LD_LIBRARY_PATH
export LD_LIBRARY_PATH="$lib"
exec /usr/bin/firefox "$@"
`;

// All libraries in one folder, which only Firefox is told about. Each is one
// file under the name programs ask for (its soname), copied from what the
// package's link names: a package of an account has no links.
fn build(src, out) {
    mkdir(join_path(out, "lib"));
    for library in [
        src.freeworld + "/usr/lib64/ffmpeg/libavcodec.so.63",
        src.x264 + "/usr/lib64/libx264.so.165",
        src.x265 + "/usr/lib64/libx265.so.217",
        src.vvenc + "/usr/lib64/libvvenc.so.1.14",
        src.numactl + "/usr/lib64/libnuma.so.1",
    ] {
        copy_file(library, join_path(out, "lib/" + basename(library)));
    }
    let launcher = join_path(out, "bin/firefox");
    mkdir(dirname(launcher));
    write_file(launcher, LAUNCHER);
    chmod(launcher, 0o755);
}
