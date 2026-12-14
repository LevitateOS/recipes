const RECIPE_API = 1;
// libreoffice: a Recipe group, installed into the system root (`recipe --system install libreoffice`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a program the OS images did not ship before: its packages are the builds the
// base and desktop locks of each OS already hold, pinned by SHA-256.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: libreoffice.pins beside this file (the pinned packages and
// the group's version), written by `cargo xtask base groups acorn` (musl:
// Alpine APKs) from the seeds below. A package more than one group needs
// belongs to desktop-libs.
//
// What was checked 2026-12-14 against Alpine v3.25 community APKINDEX and our
// own downloads of the seeded packages (read, then deleted):
// - Seeds: libreoffice-common (the program, the start-centre entry, the icons,
//   the bundled OpenSymbol font and the gen backend), libreoffice-writer,
//   -calc, -impress, -draw and -math (one menu entry each) and libreoffice-qt6
//   (the Qt 6 interface plug-in, libvclplug_qt6lo.so). libreoffice-common
//   itself depends on libreoffice-lang-en_us, so the English interface comes
//   with the set; no other language pack is seeded.
// - Left out: libreoffice-base (the database frontend; its embedded databases
//   run on HSQLDB, which needs a Java runtime, and none is installed) and
//   libreoffice-connector-postgres (its D: names so:libpq.so.5, the PostgreSQL
//   client library nobody asked for). The `libreoffice` meta-package names
//   both, so it is not seeded either.
// - Spelling and document fonts come from the default set, not from here: the
//   `spelling` group (hunspell, the engine libreoffice-common links, with the
//   hunspell-en dictionary) and the `fonts-office` group (Liberation,
//   metric-compatible with Arial, Times New Roman and Courier New, so
//   documents keep their layout). English hyphenation (hyphen-en) is not in
//   any default group and there is no mythes-en in Alpine v3.25 at all, so no
//   English thesaurus.
// - The six visible menu entries are the packages' own .desktop files, each an
//   absolute link from usr/share/applications/ to usr/lib/libreoffice/share/
//   xdg/: LibreOffice Writer, LibreOffice Calc, LibreOffice Impress,
//   LibreOffice Draw, LibreOffice Math and LibreOffice (the start centre, with
//   Writer/Calc/Impress/Draw/Base/Math actions). libreoffice-xsltfilter.desktop
//   ships NoDisplay=true and is not one. The module launchers lowriter,
//   localc, loimpress, lodraw and lomath ship in the part packages.
// - Office files open in it with no default set: the five parts' MimeType
//   lines name the office document types, and look::mimeapps names no office
//   kind, so nothing overrides them. Draw also names application/pdf, but the
//   lxqt group keeps Firefox as the PDF default, so PDFs still open there.
// - The Qt 6 front end is not picked by itself in an LXQt session. Upstream's
//   choice (vcl/source/app/salplug.cxx, libreoffice-25-8 branch) detects LXQt
//   from XDG_CURRENT_DESKTOP, which startlxqt exports as "LXQt", then tries
//   kf5, gtk3_kde5, gtk3 and gen in order; qt6 sits only in the last-resort
//   list, after gtk3 and gen. The gtk3 and kf plug-ins live in libreoffice-gtk
//   and libreoffice-kf6, which are not seeded, so it would land on gen: working
//   but unthemed, with no Qt integration. configure() therefore pins
//   SAL_USE_VCLPLUGIN=qt6 on the menu entries' Exec lines, the variable
//   upstream documents for choosing the VCL plug-in (vcl/README.vars.md). It
//   is scoped to the menu so terminal and --headless use keeps upstream's own
//   choice (OOO_FORCE_DESKTOP only steers the detection, not the plug-in).
const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl-cdn.alpinelinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "app",
    category: "office",
    libc: ["musl"],
    systems: ["acornos"],
    details: "LibreOffice, the office suite: Writer, Calc, Impress, Draw and Math with the Qt 6 front end for the LXQt desktop. The database frontend is left out (its embedded databases need a Java runtime), as is the PostgreSQL connector (it needs the PostgreSQL client library). English interface; spell checking and document fonts come from the spelling and fonts-office groups.",
    homepage: "https://www.libreoffice.org/",
    license: "MPL-2.0",
    adds: #{ programs: ["libreoffice", "lowriter", "localc", "loimpress", "lodraw", "lomath"], menu: ["LibreOffice Writer", "LibreOffice Calc", "LibreOffice Impress", "LibreOffice Draw", "LibreOffice Math", "LibreOffice"] },
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, pins the Qt 6 front end on the menu entries, and writes the tree into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "libreoffice", description: "LibreOffice office suite" };   // version: libreoffice.pins

// What this group installs, by name; the generator adds what they need.
// musl: AcornOS (Alpine v3.25). LevitateOS (glibc) gets no LibreOffice recipe:
// OnlyOffice is its office program.
const PACKAGES = #{
    musl: ["libreoffice-common", "libreoffice-writer", "libreoffice-calc", "libreoffice-impress", "libreoffice-draw", "libreoffice-math", "libreoffice-qt6", "qt6-qtmultimedia-gstreamer"],
};
// musl, one more seed: libreoffice-common's media player needs qt6-qtmultimedia
// and the GStreamer libraries. Alpine adds qt6-qtmultimedia-gstreamer (512 kB,
// install_if) only when gst-plugins-good is installed too, which here is the
// screen reader's package: named here it comes with LibreOffice alone.

let deps = ["desktop-libs"];

// The Qt 6 front end on the menu entries (see above): every Exec line that
// starts LibreOffice gets SAL_USE_VCLPLUGIN=qt6 in front of it.
//
// And what pinentry's install script does: gpg asks for a key's password
// through /usr/bin/pinentry, which the package does not carry itself.
fn configure(tree) {
    if !is_file(join_path(tree, "usr/bin/pinentry-curses")) { throw "libreoffice: pinentry no longer ships /usr/bin/pinentry-curses"; }
    put_link(tree, "usr/bin/pinentry", "pinentry-curses");
    for name in ["writer", "calc", "impress", "draw", "math", "startcenter"] {
        let f = "usr/lib/libreoffice/share/xdg/" + name + ".desktop";
        put(tree, f, tree_text(tree, f).replace("Exec=libreoffice", "Exec=env SAL_USE_VCLPLUGIN=qt6 libreoffice"), 0o644);
    }
}
