const RECIPE_API = 1;
// filesystems: a Recipe group, installed into the system root (`recipe --system install filesystems`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a share of the packages the OS images shipped burned in until now: the same
// builds, pinned to the base and desktop locks of each OS.
//
// Hand-written: ABOUT, the seeds per C library and per OS, the accounts and
// the groups it needs (deps). Generated: filesystems.pins beside this file
// (the pinned packages and the group's version), written by
// `cargo xtask base groups levitate` (glibc: Fedora RPMs),
// `cargo xtask base groups acorn` (musl: Alpine APKs) and
// `cargo xtask base groups ember` (emberos: Rocky Linux RPMs) from the seeds
// below. A package more than one group needs belongs to desktop-libs.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443", "dl.rockylinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "acornos", "emberos"],
    details: "Tools to check and format exFAT drives, and NTFS-3G to read and write NTFS drives. On EmberOS (Rocky Linux 10, which has no ntfs-3g package) it is the server filesystem tools instead: exFAT, XFS, LVM, mdadm RAID and parted.",
    homepage: "https://github.com/exfatprogs/exfatprogs",
    license: "GPL-2.0-or-later",
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "filesystems", description: "Filesystem tools (exFAT and NTFS on desktops; exFAT, XFS, LVM, mdadm and parted on EmberOS)" };   // version: filesystems.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine 3.25). emberos:
// EmberOS (Rocky Linux 10.2: no ntfs-3g in BaseOS/AppStream/CRB, so the
// server tools instead — XFS, LVM2, mdadm and parted join exfatprogs).
const PACKAGES = #{
    glibc: ["exfatprogs", "ntfs-3g"],
    musl:  ["exfatprogs", "ntfs-3g"],
    emberos: ["exfatprogs", "xfsprogs", "lvm2", "mdadm", "parted"],
};

let deps = ["desktop-libs"];
