const RECIPE_API = 1;
// dev-images: a Recipe group, installed into the system root (`recipe --system install dev-images`)
// with a receipt, so it can be removed or replaced like any other recipe. Its
// packages are the builds the base and desktop locks of EmberOS hold or add,
// pinned by SHA-256.
//
// Hand-written: ABOUT, the seeds, the groups it needs (deps) and configure().
// Generated: dev-images.pins beside this file (the pinned packages and the
// group's version), written by `cargo xtask base groups ember` from the seeds
// below. A package more than one group needs belongs to desktop-libs.
//
// What building and testing the OS images takes on the system PATH, on top of
// the base, dev-tools and dev-c: writing the root images and the ISOs, what a
// kernel build runs, and virtual machines under the user's own libvirt
// (qemu:///session) with UEFI firmware.
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.rockylinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "system",
    category: "development",
    libc: ["glibc"],
    systems: ["emberos"],
    details: "What building and testing operating system images takes: mkfs.erofs, xorriso, mtools, ukify and rpmkeys; flex, bison, bc, Perl and the libelf and OpenSSL headers for kernel builds; and virtual machines with QEMU/KVM, libvirt (qemu:///session), UEFI firmware and passt networking. It brings the Rust toolchain from dev-rust.",
    homepage: "https://libvirt.org",
    license: "GPL-2.0-only AND GPL-2.0-or-later AND GPL-3.0-or-later AND LGPL-2.1-or-later AND Apache-2.0 AND BSD-2-Clause-Patent AND BSD-3-Clause AND MIT",
    adds: #{ programs: ["mkfs.erofs", "dump.erofs", "xorriso", "mmd", "mcopy", "ukify", "rpmkeys", "flex", "bison", "m4", "bc", "perl", "qemu-img", "virsh", "virt-install", "passt"], menu: [] },
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "dev-images", description: "Tools to build and test operating system images" };   // version: dev-images.pins

// What this group installs, by name; the generator adds what they need.
// EmberOS only (Rocky Linux 10 names). dosfstools and cpio are in the base.
const PACKAGES = #{
    glibc: [
        "erofs-utils", "xorriso", "mtools", "systemd-ukify", "rpm",
        "flex", "bison", "m4", "bc", "perl-interpreter", "perl-PathTools", "perl-Getopt-Long",
        "elfutils-libelf-devel", "openssl-devel",
        "qemu-kvm", "qemu-img", "libvirt-client", "libvirt-daemon-driver-qemu", "virt-install", "edk2-ovmf", "passt",
    ],
};

// dev-rust brings cargo, which builds our programs; manuals, filesystems and
// firewall own libraries that virtual machines need here.
let deps = ["dev-c", "dev-rust", "dev-tools", "manuals", "filesystems", "firewall", "desktop-libs"];
