const RECIPE_API = 1;
// filesystems: a Recipe group, installed into the system root (`recipe --system install filesystems`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a share of the packages the OS images shipped burned in until now: the same
// builds, pinned to the base and desktop locks of each OS.
//
// Hand-written: ABOUT, the seeds per C library and per OS, the accounts, the
// groups it needs (deps) and configure. Generated: filesystems.pins beside this file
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
    systems: ["levitateos", "acornos", "emberos", "bloodloss"],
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

fn want(tree, unit, target) {
    tree_text(tree, "usr/lib/systemd/system/" + unit);
    put_link(tree, "etc/systemd/system/" + target + ".wants/" + unit, "/usr/lib/systemd/system/" + unit);
}

// Only EmberOS has LVM and mdadm here (each known by a file of its own). The
// packages' install scripts never run, so what they enable is linked here:
// LVM watches its snapshots, thin pools and mirrors through dmeventd, and
// RAID arrays are read through once a week to find bad blocks.
fn configure(tree) {
    if is_file(join_path(tree, "usr/lib/udev/rules.d/11-dm-lvm.rules")) {
        want(tree, "lvm2-monitor.service", "sysinit.target");
        want(tree, "lvm2-lvmpolld.socket", "sysinit.target");
        // Look for LVM volumes in /sys first: `lvm vgchange --monitor` reads
        // every disk. The unit still counts as started without one, because
        // its stop is needed for volumes that appear later.
        put(tree, "etc/systemd/system/lvm2-monitor.service.d/50-conditional.conf",
            "[Service]\nExecStart=\nExecStart=/bin/sh -c 'for d in /sys/block/dm-*/dm/uuid; do [ -r \"$d\" ] && read -r u < \"$d\" && case \"$u\" in LVM-*) exec /usr/sbin/lvm vgchange --monitor y ;; esac; done; exit 0'\nExecStop=\nExecStop=/bin/sh -c 'for d in /sys/block/dm-*/dm/uuid; do [ -r \"$d\" ] && read -r u < \"$d\" && case \"$u\" in LVM-*) exec /usr/sbin/lvm vgchange --monitor n ;; esac; done; exit 0'\n",
            0o644);
    }
    if is_file(join_path(tree, "usr/sbin/dmeventd")) {
        want(tree, "dm-event.socket", "sockets.target");
    }
    if is_file(join_path(tree, "usr/lib/udev/rules.d/64-md-raid-assembly.rules")) {
        want(tree, "raid-check.timer", "timers.target");
    }
}
