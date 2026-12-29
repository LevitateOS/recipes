const RECIPE_API = 1;
// thumbnailers: a Recipe group, installed into the system root (`recipe --system install thumbnailers`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a share of the packages the OS images shipped burned in until now: the same
// builds, pinned to the base and desktop locks of each OS.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: thumbnailers.pins beside this file (the pinned packages and
// the group's version), written by `cargo xtask base groups levitate` (glibc:
// Fedora RPMs) and `cargo xtask base groups acorn` (musl: Alpine APKs) from the
// seeds below. A package more than one group needs belongs to desktop-libs.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "system",
    category: "media",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "acornos", "bloodloss"],
    details: "Thumbnails of images, documents and videos in the file manager.",
    homepage: "https://kde.org",
    license: "GPL-2.0-or-later",
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "thumbnailers", description: "File thumbnails" };   // version: thumbnailers.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine 3.25).
const PACKAGES = #{
    glibc: ["kdegraphics-thumbnailers", "ffmpegthumbs"],
    musl:  ["ffmpegthumbnailer"],
};

let deps = ["desktop-libs"];

// Alpine has no PDF thumbnailer, so poppler's pdftoppm is one (poppler-utils comes
// from desktop-libs, because printing needs it too): the first page,
// written to standard output, because pdftoppm adds .png to a file name itself.
fn configure(tree) {
    if PACKAGE_FORMAT != "apk" { return; }
    put(tree, "usr/libexec/rec-pdf-thumbnailer", "#!/bin/sh\nexec pdftoppm -png -singlefile -scale-to \"$3\" \"$1\" > \"$2\"\n", 0o755);
    put(tree, "usr/share/thumbnailers/rec-pdf.thumbnailer",
        "[Thumbnailer Entry]\nTryExec=pdftoppm\nExec=/usr/libexec/rec-pdf-thumbnailer %i %o %s\nMimeType=application/pdf;\n", 0o644);
}
