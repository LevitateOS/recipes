const RECIPE_API = 1;
// plasma: a Recipe group, installed into the system root (`recipe --system install plasma`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a share of the packages the OS images shipped burned in until now: the same
// builds, pinned to the base and desktop locks of each OS.
//
// Hand-written: ABOUT, the seeds per C library and the groups it needs (deps),
// and configure, which writes the look through look.rhai from the OS facts
// (os-facts.rhai). Generated: plasma.pins beside this file (the pinned packages
// and the group's version), written by `cargo xtask base groups levitate`
// (glibc: Fedora RPMs) and `cargo xtask base groups acorn` (musl: Alpine APKs)
// from the seeds below. A package more than one group needs belongs to
// desktop-libs.
import "os-facts.rhai" as os_facts;
import "look.rhai" as look;
import "lockscreen.rhai" as lockscreen;

const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "kojipkgs.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["glibc"],
    systems: ["levitateos", "bloodloss"],
    details: "KDE Plasma on Wayland: the workspace and panel, KWin with Xwayland for X11 programs, sound and screen settings, power management, the system information centre, GTK theming, the Breeze theme and icons, the desktop portal, the polkit agent, the wallet unlocked at login and the crash handler, with battery state, power profiles and mounting removable drives. LevitateOS's default desktop; removing it and installing another desktop is how desktops are changed.",
    homepage: "https://kde.org/plasma-desktop/",
    license: "GPL-2.0-or-later AND LGPL-2.1-or-later AND GPL-3.0-or-later",
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "plasma", description: "The KDE Plasma desktop on Wayland" };   // version: plasma.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine 3.25).
// kf6-kimageformats: the image formats KDE's programs and thumbnails read
// beyond Qt's own (AVIF and others). xdg-user-dirs: makes Documents, Pictures
// and the other user folders at login (Fedora's kde-settings, which the lock
// leaves out, required it).
const PACKAGES = #{
    glibc: [
        "plasma-desktop", "plasma-workspace", "kwin", "xorg-x11-server-Xwayland", "plasma-pa",
        "powerdevil", "kscreen", "kinfocenter", "kde-gtk-config", "breeze-gtk",
        "xdg-desktop-portal-kde", "polkit-kde", "kwalletmanager5", "pam-kwallet", "upower",
        "power-profiles-daemon", "udisks2", "kf6-kimageformats", "xdg-user-dirs"
    ],
};

let deps = ["desktop-libs", "audio", "fonts", "spelling"];

// What the OS builder's desktop policy did for Plasma, moved here so it goes
// with Plasma: power profiles at boot, Recipe as the software app on the
// panel and in the menu's favourites (Discover is not shipped), the default
// applications, the look (colour schemes from the OS's
// palettes, KDE's Breeze Global Theme of the starting mode, Breeze icons and
// cursor), the OS's mark on the start button, the OS's wallpaper as Plasma's
// default, and what a user at the machine may do without the administrator's
// password. The wallpapers and the mark are the base's files (the image's
// branding); this only points at them. Fedora's look (its Global Themes, logos
// and backgrounds, kde-settings) is not in the lock: what kde-settings set
// that the desktop needs (the menu's favourites, the empty session at login,
// no file indexing of the home folder, the clock's authorization) is written
// here.
fn configure(tree) {
    let os = if HOST_OS_ID != () { os_facts::of_os(HOST_OS_ID) } else { os_facts::of(PACKAGE_FORMAT) };
    let mode = os.appearance;
    enable_service(tree, "power-profiles-daemon.service", "");
    put(tree, "etc/systemd/system/power-profiles-daemon.service.d/50-after-graphical.conf",
        "[Unit]\nAfter=graphical.target\n",
        0o644);
    // udisks2 brings mdadm, whose install script never runs: RAID arrays are
    // read through once a week to find bad blocks, as Fedora does.
    if is_file(join_path(tree, "usr/lib/udev/rules.d/64-md-raid-assembly.rules")) {
        tree_text(tree, "usr/lib/systemd/system/raid-check.timer");
        put_link(tree, "etc/systemd/system/timers.target.wants/raid-check.timer", "/usr/lib/systemd/system/raid-check.timer");
    }
    // Documents, Pictures and the other user folders are made at login by this
    // unit: Plasma started by systemd skips the package's autostart entry, and
    // Fedora's presets enable the unit instead.
    tree_text(tree, "usr/lib/systemd/user/xdg-user-dirs.service");
    put_link(tree, "etc/systemd/user/graphical-session-pre.target.wants/xdg-user-dirs.service", "/usr/lib/systemd/user/xdg-user-dirs.service");
    // Plasma's shell stops before the user's D-Bus: its own unit only waits for
    // dbus.socket, so at shutdown the bus could go first, and the shell then
    // sometimes hung until its 40-second limit. A shell that hangs all the same
    // is ended after 10 seconds.
    tree_text(tree, "usr/lib/systemd/user/plasma-plasmashell.service");
    put(tree, "usr/lib/systemd/user/plasma-plasmashell.service.d/50-stop-before-dbus.conf",
        "[Unit]\nAfter=dbus-broker.service\n\n[Service]\nTimeoutStopSec=10s\n",
        0o644);
    // The Secret Service (org.freedesktop.secrets), where programs keep their
    // sign-ins through libsecret. KWallet's ksecretd provides it, but upstream
    // ships no D-Bus activation file for that name: a login with a password
    // starts ksecretd through pam_kwallet, and after an automatic login nothing
    // did. A unit starts it, not Exec alone, so that a call from SSH or a
    // console is refused at once (ksecretd aborts without a display), and so is
    // one from a person who turned KWallet's Secret Service off for another
    // provider. A provider that already has the name is left alone.
    let secrets = "usr/share/dbus-1/services/org.freedesktop.secrets.service";
    if is_file(join_path(tree, secrets)) { throw "plasma: a package now ships " + secrets + "; drop this recipe's own"; }
    put(tree, secrets, "[D-BUS Service]\nName=org.freedesktop.secrets\nExec=/usr/bin/ksecretd\nSystemdService=ksecretd.service\n", 0o644);
    put(tree, "usr/lib/systemd/user/ksecretd.service",
        "[Unit]\nDescription=KDE Wallet as the Secret Service (org.freedesktop.secrets)\nPartOf=graphical-session.target\n" +
        "ConditionEnvironment=|WAYLAND_DISPLAY\nConditionEnvironment=|DISPLAY\n\n" +
        "[Service]\nType=dbus\nBusName=org.freedesktop.secrets\n" +
        "ExecCondition=/bin/sh -c '[ \"$(kreadconfig6 --file kwalletrc --group org.freedesktop.secrets --key apiEnabled --default true)\" != false ]'\n" +
        "ExecStart=/usr/bin/ksecretd\nSlice=background.slice\nTimeoutStartSec=20s\n",
        0o644);
    // Nothing provides the Unity GTK module its user unit starts.
    put_link(tree, "etc/systemd/user/unity-gtk-module.service", "/dev/null");

    // The default application for each kind of file.
    let apps = #{ browser: "org.mozilla.firefox.desktop", files: "org.kde.dolphin.desktop", text: "org.kde.kwrite.desktop",
                  image: "org.kde.gwenview.desktop;org.mozilla.firefox.desktop", pdf: "org.mozilla.firefox.desktop", archive: "org.kde.ark.desktop" };
    put(tree, "etc/xdg/mimeapps.list", look::mimeapps(apps), 0o644);

    // Recipe in Discover's place on the panel and in the menu's favourites,
    // and the OS's mark on the new start button (Breeze's panel template
    // names the launcher without an icon). Kickoff reads its `favorites` from
    // its configuration.
    let recipe = "org.levitateos.recipe.desktop";
    let name = "distributor-logo-" + os.id;
    let panel = "usr/share/plasma/layout-templates/org.kde.plasma.desktop.defaultPanel/contents/layout.js";
    let tasks = "panel.addWidget(\"org.kde.plasma.icontasks\")";
    let kickoff = "panel.addWidget(\"org.kde.plasma.kickoff\")";
    let text = tree_text(tree, panel);
    if !text.contains(tasks) { throw "plasma: the default panel no longer adds the icon task manager"; }
    if !text.contains(kickoff) { throw "plasma: the default panel no longer adds the application launcher"; }
    let launchers = "applications:systemsettings.desktop,applications:" + recipe + ",preferred://filemanager,preferred://browser";
    let favourites = "preferred://browser,systemsettings.desktop,org.kde.dolphin.desktop,org.kde.kwrite.desktop,org.kde.konsole.desktop," + recipe;
    text = text.replace(tasks, "var tasks = " + tasks + "\ntasks.currentConfigGroup = [\"General\"]\ntasks.writeConfig(\"launchers\", \"" + launchers + "\")");
    text = text.replace(kickoff, "var kickoff = " + kickoff + "\nkickoff.currentConfigGroup = [\"General\"]\nkickoff.writeConfig(\"icon\", \"" + name + "\")\nkickoff.writeConfig(\"favorites\", \"" + favourites + "\")");
    put(tree, panel, text, 0o644);

    // The look: one cursor theme everywhere, the OS's colour schemes, the
    // starting mode's Global Theme naming them, Breeze icons of that mode.
    // The fallback cursor theme file (usr/share/icons/default/index.theme)
    // is libXcursor's, in desktop-libs, so Plasma names its cursor in its own
    // settings instead (KWin and the KDE apps read kcminputrc).
    tree_text(tree, "usr/share/icons/breeze_cursors/index.theme");
    put(tree, "etc/xdg/kcminputrc", "[Mouse]\ncursorTheme=breeze_cursors\n", 0o644);
    let lnf = "usr/share/plasma/look-and-feel/";
    let bloodloss = os.id == "bloodloss";
    let theme = if bloodloss { "org.levitateos.blood.desktop" } else if mode == "dark" { "org.kde.breezedark.desktop" } else { "org.kde.breeze.desktop" };
    if bloodloss {
        // BLOODLOSS ships its complete Plasma 6 look in blood/desktop/
        // (installed by distro/builder/src/blood_desktop.rs) and the
        // Inter and JetBrains Mono fonts in /usr/share/fonts/bloodloss/.
        let globals = "[KDE]\nLookAndFeelPackage=org.levitateos.blood.desktop\nwidgetStyle=Breeze\n\n";
        globals += "[General]\nColorScheme=Blood\naccentColorFromWallpaper=false\n";
        globals += "font=JetBrains Mono,12,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\n";
        globals += "fixed=JetBrains Mono,12,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\n";
        globals += "menuFont=JetBrains Mono,12,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\n";
        globals += "toolBarFont=JetBrains Mono,12,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\n";
        globals += "smallestReadableFont=Inter,10.5,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\n\n";
        globals += "[WM]\nactiveFont=JetBrains Mono,12,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\n\n";
        globals += "[Icons]\nTheme=Blood\n\n";
        globals += look::kde_colour_groups(os, mode);
        put(tree, "etc/xdg/kdeglobals", globals, 0o644);
        put(tree, "etc/xdg/kwinrc",
            "[org.kde.kdecoration2]\nBorderSizeAuto=false\nlibrary=org.kde.kwin.aurorae.v2\ntheme=__aurorae__svg__Blood\nBorderSize=Tiny\nButtonsOnLeft=M\nButtonsOnRight=IAX\n",
            0o644);
        put(tree, "etc/xdg/plasmashellrc", "[Shell]\nShellPackage=org.levitateos.blood.shell\n", 0o644);
        put(tree, "etc/xdg/plasmarc", "[Theme]\nname=blood\n", 0o644);
        put(tree, "etc/xdg/ksplashrc", "[KSplash]\nEngine=KSplashQML\nTheme=org.levitateos.blood.desktop\n", 0o644);
    } else {
        for m in ["light", "dark"] {
            put(tree, "usr/share/color-schemes/" + look::scheme_name(os, m) + ".colors", look::kde_colour_scheme(os, m), 0o644);
        }
        // Plasma copies a Global Theme's defaults into each user's kdedefaults,
        // which is read ahead of /etc/xdg: Breeze's name Breeze's colour schemes
        // and its wallpaper, so they name the OS's.
        let found = false;
        for pair in [["org.kde.breeze.desktop", "BreezeLight", "light"], ["org.kde.breezedark.desktop", "BreezeDark", "dark"],
                     ["org.kde.breezetwilight.desktop", "", ""]] {
            let defaults = lnf + pair[0] + "/contents/defaults";
            let t = tree_text(tree, defaults);
            let wallpaper = "Image=Next\n";
            if !t.contains(wallpaper) { throw "plasma: the Global Theme " + pair[0] + " no longer names its wallpaper (Image=Next)"; }
            t = t.replace(wallpaper, "Image=" + os.name + "\n");
            if pair[1] != "" {
                let packaged = "ColorScheme=" + pair[1] + "\n";
                if !t.contains(packaged) { throw "plasma: the Global Theme " + pair[0] + " no longer names the colour scheme " + pair[1]; }
                t = t.replace(packaged, "ColorScheme=" + look::scheme_name(os, pair[2]) + "\n");
            }
            put(tree, defaults, t, 0o644);
            if pair[0] == theme { found = true; }
        }
        if !found { throw "plasma: the Global Theme " + theme + " is not in the packages"; }
        let globals = "[KDE]\nLookAndFeelPackage=" + theme + "\n\n";
        globals += "[General]\nColorScheme=" + look::scheme_name(os, mode) + "\naccentColorFromWallpaper=false\n\n";
        globals += "[Icons]\nTheme=" + look::icon_theme(mode) + "\n\n";
        globals += look::kde_colour_groups(os, mode);
        put(tree, "etc/xdg/kdeglobals", globals, 0o644);
    }
    let about = "[General]\nLogoPath=/usr/share/icons/hicolor/scalable/apps/" + name + ".svg\nVariant=Desktop\n";
    if os.home_url != "" { about += "Website=" + os.home_url + "\n"; }
    put(tree, "etc/xdg/kcm-about-distrorc", about, 0o644);

    // The OS's wallpaper is also what /usr/share/wallpapers/Default names.
    put_link(tree, "usr/share/wallpapers/Default", os.name);

    // The lock screen reads as the login screen (same wallpaper through the
    // packaged wallpaper handling, the login's header and button): only
    // presentation, never the authentication logic. BLOODLOSS owns its own
    // lock and leave screens in org.levitateos.blood.shell.
    if !bloodloss {
        lockscreen::apply(tree, os, mode);
    }

    // What Fedora's kde-settings set for every user, as the defaults of
    // /etc/xdg: a start with an empty session (Plasma restores the previous
    // one otherwise) and no indexing of the home folder (Baloo indexes it
    // otherwise, which costs a first boot its speed).
    put(tree, "etc/xdg/ksmserverrc", "[General]\nloginMode=emptySession\n", 0o644);
    put(tree, "etc/xdg/baloofilerc", "[General]\nexclude folders[$e]=$HOME\n", 0o644);

    put(tree, "usr/share/polkit-1/rules.d/50-" + os.id + "-desktop.rules", look::desktop_polkit_rules(), 0o644);
    // Setting the clock in System Settings asks for no password for the
    // wheel group (kde-settings allowed it for the wheel group). Anyone else
    // falls through to the defaults.
    put(tree, "usr/share/polkit-1/rules.d/50-" + os.id + "-plasma.rules",
        "polkit.addRule(function(action, subject) {\n    if (subject.active && subject.local && subject.isInGroup(\"wheel\") && action.id == \"org.kde.kcontrol.kcmclock.save\") {\n        return polkit.Result.YES;\n    }\n});\n", 0o644);

    // Guest defaults (docs/reclogin-guest.md): the login screen copies
    // /usr/share/reclogin/guest-home/ into the guest's new home at every
    // guest login. The guest has no password, so a locked screen could never
    // be opened, and a wallet that asks to be created is noise in a session
    // that is thrown away. Plain files nothing else reads: harmless without
    // the login screen.
    //  kscreenlockerrc (kscreenlocker's kscreenlockersettings.kcfg, group
    //  Daemon): no automatic lock after idle (Autolock), none when the
    //  screen blanks (Lock), none on suspend (LockOnResume); and a lock by
    //  the shortcut needs no password (RequirePassword=false makes it a
    //  grace lock that any input ends).
    //  kdeglobals: KAuthorized's action restriction lock_screen, which
    //  kscreenlocker checks before it registers the lock shortcut and before
    //  it answers the Lock D-Bus call (the menu's Lock Screen).
    //  kwalletrc (kwallet's kwalletsettings.kcfg): the wallet daemons stay off
    //  and the first-use wizard is marked done.
    let guest = "usr/share/reclogin/guest-home/.config/";
    put(tree, guest + "kscreenlockerrc", "[Daemon]\nAutolock=false\nLock=false\nLockOnResume=false\nLockOnStart=false\nRequirePassword=false\n", 0o644);
    put(tree, guest + "kdeglobals", "[KDE Action Restrictions]\naction/lock_screen=false\n", 0o644);
    put(tree, guest + "kwalletrc", "[Wallet]\nEnabled=false\nFirst Use=false\n\n[KSecretD]\nEnabled=false\n", 0o644);
}
