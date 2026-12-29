const RECIPE_API = 1;
// lxqt: a Recipe group, installed into the system root (`recipe --system install lxqt`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a share of the packages the OS images shipped burned in until now: the same
// builds, pinned to the base and desktop locks of each OS.
//
// Hand-written: ABOUT, the seeds per C library and the groups it needs (deps),
// and configure, which writes the look through look.rhai from the OS facts
// (os-facts.rhai). Generated: lxqt.pins beside this file (the pinned packages
// and the group's version), written by `cargo xtask base groups levitate`
// (glibc: Fedora RPMs) and `cargo xtask base groups acorn` (musl: Alpine APKs)
// from the seeds below. A package more than one group needs belongs to
// desktop-libs.
import "os-facts.rhai" as os_facts;
import "look.rhai" as look;
import "lockscreen.rhai" as lockscreen;

const NEEDS = #{
    outputs: #{ system: "directory" },
    network: ["dl.fedoraproject.org:443", "dl-cdn.alpinelinux.org:443"],
    memory_mib: 4096,
    storage_max_objects: 262144,
    timeout_secs: 7200,
};

const ABOUT = #{
    kind: "system",
    category: "utilities",
    libc: ["musl"],
    systems: ["acornos"],
    details: "LXQt on X11 (XLibre): the session, panel, runner, settings, notifications, power management, the polkit agent and Openbox, with the picom compositor, gvfs for removable drives, Android phones, cameras and network shares, the desktop portals, keyboard and monitor settings, notify-send and the Adwaita cursor theme. AcornOS's default desktop; removing it and installing another desktop is how desktops are changed.",
    homepage: "https://lxqt-project.org",
    license: "LGPL-2.1-or-later AND GPL-2.0-or-later AND GPL-3.0-or-later",
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "lxqt", description: "The LXQt desktop on X11" };   // version: lxqt.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine 3.25). upower: LXQt's
// power management and battery display talk to it, and its power profiles come
// from power-profiles-daemon, which D-Bus starts on demand.
// gvfs-fuse: programs without gvfs open files on phones and shares through it.
// gvfs-avahi and wsdd (gvfs starts it): the computers and NAS boxes under
// Network. Windows computers, which wsdd looks for, show up only when the
// firewall lets their answers in (UDP from port 3702).
// openrc-settingsd: the D-Bus services the time and date settings change the
// clock, the time zone and NTP through. redshift: night light, off until its
// menu entry is started. xev: rec-displays, below.
// xscreensaver-extras and xscreensaver-gl-extras: xscreensaver-systemd and
// xscreensaver-gfx, which Alpine ships with the animations (configure).
// qtxdg-tools: qtxdg-mat, which xdg-open runs on LXQt to open a folder or file.
const PACKAGES = #{
    musl: [
        "lxqt-desktop", "picom", "gvfs", "gvfs-mtp", "gvfs-gphoto2", "gvfs-smb", "gvfs-nfs",
        "gvfs-fuse", "gvfs-dav", "gvfs-avahi", "wsdd", "udisks2", "upower", "power-profiles-daemon",
        "openrc-settingsd", "openrc-settingsd-openrc", "redshift", "xfce4-clipman-plugin", "xev",
        "xscreensaver-extras", "xscreensaver-gl-extras", "qtxdg-tools",
        "xdg-desktop-portal", "xdg-desktop-portal-lxqt", "setxkbmap", "xrandr", "dbus-x11",
        "adwaita-icon-theme", "breeze-icons"
    ],
};

// The account of wsdd's own service (gvfs runs wsdd as the person), which Alpine
// makes in an install script.
const ACCOUNTS = #{ musl: ["g wsdd -", "u wsdd - 'Web Services Discovery daemon' /dev/null /sbin/nologin"] };

let deps = ["desktop-libs", "xlibre", "qterminal", "pcmanfm-qt", "lxqt-archiver"];

// The keyboard-backlight and screen reader shortcuts (configure() writes this
// beside the packaged defaults, which stay as shipped): XF86 keys, one entry
// each for brighter, dimmer and on/off, and Meta+Alt+S, Plasma's key, for Orca.
const SHORTCUTS = `# Keyboard backlight and screen reader (see lxqt.rhai): read with the packaged
# usr/share/lxqt/globalkeyshortcuts.conf, which keeps the other defaults.
[XF86KbdBrightnessUp.32]
Comment=Keyboard backlight up
Enabled=true
Exec=/usr/libexec/rec-kbd-backlight, up

[XF86KbdBrightnessDown.33]
Comment=Keyboard backlight down
Enabled=true
Exec=/usr/libexec/rec-kbd-backlight, down

[XF86KbdLightOnOff.34]
Comment=Keyboard backlight on/off
Enabled=true
Exec=/usr/libexec/rec-kbd-backlight, toggle

[Meta%2BAlt%2BS.35]
Comment=Screen reader
Enabled=true
Exec=orca, --replace
`;

// What the shortcuts above run. Busybox sh only.
const REC_KBD_BACKLIGHT = `#!/bin/sh
set -u
BUS=org.freedesktop.UPower
OBJ=/org/freedesktop/UPower/KbdBacklight
IFACE=org.freedesktop.UPower.KbdBacklight
get() {
    dbus-send --system --print-reply --dest="$BUS" "$OBJ" "$IFACE.$1" 2>/dev/null | awk '/int32/ {print $2; exit}'
}
MAX=$(get GetMaxBrightness)
CUR=$(get GetBrightness)
case "$MAX" in ''|*[!0-9]*) exit 0;; esac
case "$CUR" in ''|*[!0-9]*) exit 0;; esac
if [ "$MAX" -le 0 ]; then exit 0; fi
if [ $# -eq 0 ]; then exit 0; fi
STEP=$((MAX / 10 + 1))
case "$1" in
    up) NEW=$((CUR + STEP)); [ "$NEW" -gt "$MAX" ] && NEW=$MAX;;
    down) NEW=$((CUR - STEP)); [ "$NEW" -lt 0 ] && NEW=0;;
    toggle) if [ "$CUR" -gt 0 ]; then NEW=0; else NEW=$MAX; fi;;
    *) exit 0;;
esac
dbus-send --system --dest="$BUS" "$OBJ" "$IFACE.SetBrightness" "int32:$NEW" >/dev/null 2>&1
exit 0
`;

// Nothing in LXQt acts on a screen that is plugged in or unplugged, so this does,
// for the whole session: a new screen extends the desktop to the right, an
// unplugged one gives its part back, and screens that come back get the layout
// they had in this session. It acts only on such a change, never at the start,
// so a layout the user saved, or a panel that is off under a closed lid, stays.
// Busybox sh only.
const REC_DISPLAYS = `#!/bin/sh
set -u
# What xrandr says now, one word per screen:
#   CONNECTED  every connected output with its preferred size (HDMI-1:1920x1080)
#   ACTIVE, DARK  the connected outputs that show a picture, and those that do not
#   GONE  unplugged outputs that still hold a part of the desktop
#   RIGHT  the rightmost active output; LAYOUT  the xrandr options for all of it
look() {
    CONNECTED=""; ACTIVE=""; DARK=""; GONE=""; RIGHT=""; LAYOUT=""
    while read -r KEY REST; do
        case "$KEY" in
            connected) CONNECTED=$REST;;
            active) ACTIVE=$REST;;
            dark) DARK=$REST;;
            gone) GONE=$REST;;
            right) RIGHT=$REST;;
            layout) LAYOUT=$REST;;
        esac
    done <<EOF
$(xrandr --current 2>/dev/null | awk '
    /^[^ \t]+ (connected|disconnected)/ {
        out = $1; geo = ""; turn = "normal"; first = ($3 == "primary") ? " --primary" : ""
        if (match($0, /[0-9]+x[0-9]+[+][0-9]+[+][0-9]+/)) {
            geo = substr($0, RSTART, RLENGTH)
            rest = substr($0, RSTART + RLENGTH); sub(/[(].*/, "", rest)
            if (match(rest, /left|right|inverted/)) turn = substr(rest, RSTART, RLENGTH)
        }
        if ($2 == "disconnected") { if (geo != "") gone = gone " " out; out = ""; next }
        n++; name[n] = out; best[n] = ""
        if (geo == "") { dark = dark " " out; next }
        active = active " " out
        split(geo, g, /[x+]/)
        if (right == "" || g[1] + g[3] > edge) { right = out; edge = g[1] + g[3] }
        next
    }
    /^[^ \t]/ { out = ""; next }
    out != "" {
        if (best[n] == "" || /[+]/) if (!(n in fixed)) { best[n] = $1; if (/[+]/) fixed[n] = 1 }
        if (geo != "" && match($0, /[0-9.]+[*]/))
            layout = layout " --output " out " --mode " $1 " --rate " substr($0, RSTART, RLENGTH - 1) " --pos " g[3] "x" g[4] " --rotate " turn first
    }
    END {
        for (i = 1; i <= n; i++) all = all " " name[i] ":" best[i]
        print "connected" all; print "active" active; print "dark" dark
        print "gone" gone; print "right " right; print "layout" layout
    }')
EOF
}
# Keep the layout of the screens that are connected now; the newest one counts.
remember() {
    LAYOUTS=$(printf '%s\n' "$LAYOUTS" | grep -vF "|$CONNECTED|"; printf '|%s|%s\n' "$CONNECTED" "$LAYOUT")
}
react() {
    look
    # Nothing connected: a screen that sleeps or is switched off. Leave it.
    if [ -z "$CONNECTED" ]; then return; fi
    if [ "$CONNECTED" = "$LAST" ]; then remember; return; fi
    BEFORE=" $LAST"
    LAST=$CONNECTED
    OFF=""
    for O in $GONE; do
        case "$BEFORE" in *" $O:"*) OFF="$OFF --output $O --off";; esac
    done
    KNOWN=$(printf '%s\n' "$LAYOUTS" | awk -F'|' -v s="$CONNECTED" '$2 == s { print $3 }')
    if [ -n "$KNOWN" ]; then
        REST=""
        for O in $ACTIVE; do
            case "$KNOWN " in *"--output $O "*) ;; *) REST="$REST --output $O --off";; esac
        done
        xrandr $OFF $REST $KNOWN && return
    fi
    NEW=""
    for O in $DARK; do
        case "$BEFORE" in *" $O:"*) continue;; esac
        NEW="$NEW --output $O --auto"
        if [ -n "$RIGHT" ]; then NEW="$NEW --right-of $RIGHT"; fi
        RIGHT=$O
    done
    # The last screen in use was unplugged: use one that is left.
    if [ -z "$RIGHT" ]; then
        for O in $DARK; do NEW="--output $O --auto"; break; done
    fi
    if [ -n "$OFF$NEW" ]; then xrandr $OFF $NEW; fi
}
LAYOUTS=""
xev -root -event randr 2>/dev/null | {
    look
    LAST=$CONNECTED
    remember
    while read -r LINE; do
        case "$LINE" in *XRROutputChangeNotifyEvent*) react;; esac
    done
}
exit 0
`;

const REC_DISPLAYS_DESKTOP = `[Desktop Entry]
Type=Application
Name=Screens
Comment=Uses a screen when it is plugged in
TryExec=/usr/libexec/rec-displays
Exec=/usr/libexec/rec-displays
OnlyShowIn=LXQt;
X-LXQt-Module=true
`;

// Clipman keeps what was copied after its program closes. Its packaged entry is
// hidden and for Xfce only.
const REC_CLIPMAN_DESKTOP = `[Desktop Entry]
Type=Application
Name=Clipboard
TryExec=xfce4-clipman
Exec=xfce4-clipman
OnlyShowIn=LXQt;
X-LXQt-Need-Tray=true
`;

// LXQt's power settings where its own defaults are wrong for a laptop: with a
// nearly empty battery, suspend after the 30 seconds' warning instead of nothing
// (4: suspend); the power button asks (6: the leave dialog) instead of shutting
// down at once.
// No suspend on idle: LXQt ignores a program's request to stay awake, so it would suspend during a call.
const POWER_CONF = `[General]
powerLowAction=4
powerKeyAction=6
`;

// Night light: warm from evening to morning by the clock, so it asks no location
// service. In /etc/redshift.conf because redshift 1.12 does not find a file in
// /etc/xdg. A user's own ~/.config/redshift/redshift.conf replaces it.
const REDSHIFT_CONF = `[redshift]
adjustment-method=randr
temp-day=6500
temp-night=4000
dawn-time=6:00-7:45
dusk-time=18:35-20:15
`;

// XScreenSaver's packaged defaults (usr/lib/X11/app-defaults/XScreenSaver)
// with the desktop's behaviour and the login page's look: lock on, no grace
// time, blank after 10 idle minutes, the screen off 5 minutes later (DPMS on,
// all three stages at 15 minutes: X wants standby <= suspend <= off), no
// animation (configure() leaves the animations out, so random would show
// nothing: mode blank), no splash and no
// news feed (textMode file with an empty textFile fetches nothing), and the
// password dialog in the OS's dark palette with Noto (what the fonts group
// installs: the login page's serif headings and sans body). The unlock button
// is the login page's button (lockscreen.rhai's button_fill/button_text), not
// the desktop accent. The heading and
// "Password:" texts stay as shipped: both are compiled into xscreensaver-auth
// (see its strings), with no resource to set them.
fn xscreensaver_defaults(tree, os, p) {
    let f = "usr/lib/X11/app-defaults/XScreenSaver";
    let t = tree_text(tree, f);
    t = look::xresource_set(t, "mode", "blank");
    t = look::xresource_set(t, "timeout", "0:10:00");
    t = look::xresource_set(t, "lock", "True");
    t = look::xresource_set(t, "lockTimeout", "0:00:00");
    t = look::xresource_set(t, "dpmsEnabled", "True");
    t = look::xresource_set(t, "dpmsStandby", "0:15:00");
    t = look::xresource_set(t, "dpmsSuspend", "0:15:00");
    t = look::xresource_set(t, "dpmsOff", "0:15:00");
    t = look::xresource_set(t, "splash", "False");
    t = look::xresource_set(t, "textMode", "file");
    t = look::xresource_set(t, "Dialog.headingFont", "Noto Serif bold 16");
    t = look::xresource_set(t, "Dialog.bodyFont", "Noto Sans 14");
    t = look::xresource_set(t, "Dialog.errorFont", "Noto Sans bold 14");
    t = look::xresource_set(t, "Dialog.labelFont", "Noto Sans 12");
    t = look::xresource_set(t, "Dialog.unameFont", "Noto Serif 12");
    t = look::xresource_set(t, "Dialog.buttonFont", "Noto Sans bold 14");
    t = look::xresource_set(t, "Dialog.dateFont", "Noto Sans 9");
    t = look::xresource_set(t, "default.Dialog.foreground", p.text);
    t = look::xresource_set(t, "default.Dialog.background", p.surface);
    t = look::xresource_set(t, "default.Dialog.button.foreground", lockscreen::button_text(os));
    t = look::xresource_set(t, "default.Dialog.button.background", lockscreen::button_fill(os));
    t = look::xresource_set(t, "default.Dialog.text.foreground", p.text);
    t = look::xresource_set(t, "default.Dialog.text.background", p.surface_sunken);
    t = look::xresource_set(t, "default.Dialog.error.foreground", p.bad);
    t = look::xresource_set(t, "default.Dialog.logo.background", p.surface_raised);
    t = look::xresource_set(t, "default.Dialog.topShadowColor", p.surface_raised);
    t = look::xresource_set(t, "default.Dialog.bottomShadowColor", p.surface_sunken);
    t = look::xresource_set(t, "default.Dialog.thermometer.foreground", p.accent);
    t = look::xresource_set(t, "default.Dialog.thermometer.background", p.surface_sunken);
    t = look::xresource_set(t, "default.Dialog.borderColor", p.rule);
    t = look::xresource_set(t, "default.Dialog.borderWidth", "1");
    put(tree, f, t, 0o644);
}

// What the OS builder's desktop policy did for LXQt, moved here so it goes
// with LXQt: the default applications, the look (LXQt's theme of the
// starting mode with the OS's palette, Breeze icons, Fusion widgets, GTK in
// Adwaita, Openbox's decoration for the mode, the Adwaita cursor), the OS's
// mark on the menu button, touchpads that tap and scroll naturally, menu
// entries that do nothing useful here hidden (Hibernate, the bare
// XScreenSaver daemon), and what a user at the machine may do without the
// administrator's password. The mark is the base's file (the image's
// branding); this only points at it.
fn palette_ini(p) {
    "[Palette]\n" +
    "window_color=" + p.surface + "\n" +
    "window_text_color=" + p.text + "\n" +
    "base_color=" + p.surface_raised + "\n" +
    "text_color=" + p.text + "\n" +
    "highlight_color=" + p.accent + "\n" +
    "highlighted_text_color=" + p.surface + "\n" +
    "link_color=" + p.accent + "\n" +
    "link_visited_color=" + p.highlight + "\n" +
    "tooltip_base_color=" + p.surface_raised + "\n" +
    "tooltip_text_color=" + p.text + "\n"
}

fn copy_tree_into(src, dst) {
    mkdir(dst);
    for entry in glob_list(src + "/*") {
        let name = basename(entry);
        let to = dst + "/" + name;
        if is_dir(entry) {
            copy_tree_into(entry, to);
        } else if is_file(entry) {
            copy_file(entry, to);
        }
    }
}

fn openbox_themerc(p) {
    "border.width: 1\n" +
    "padding.width: 4\n" +
    "padding.height: 3\n" +
    "window.handle.width: 0\n" +
    "window.client.padding.width: 0\n" +
    "menu.overlap.x: -2\n" +
    "menu.border.width: 1\n" +
    "menu.border.color: " + p.rule + "\n" +
    "menu.separator.color: " + p.hairline + "\n" +
    "menu.title.bg: flat solid\n" +
    "menu.title.bg.color: " + p.surface_sunken + "\n" +
    "menu.title.text.color: " + p.text_secondary + "\n" +
    "menu.items.bg: flat solid\n" +
    "menu.items.bg.color: " + p.surface_raised + "\n" +
    "menu.items.text.color: " + p.text + "\n" +
    "menu.items.disabled.text.color: " + p.text_muted + "\n" +
    "menu.items.active.bg: flat solid\n" +
    "menu.items.active.bg.color: " + p.band + "\n" +
    "menu.items.active.text.color: " + p.on_band + "\n" +
    "window.active.title.bg: flat solid\n" +
    "window.active.title.bg.color: " + p.band + "\n" +
    "window.active.label.bg: parentrelative\n" +
    "window.active.label.text.color: " + p.on_band + "\n" +
    "window.active.border.color: " + p.rule + "\n" +
    "window.active.button.unpressed.bg: parentrelative\n" +
    "window.active.button.unpressed.image.color: " + p.on_band + "\n" +
    "window.active.button.pressed.bg: flat solid\n" +
    "window.active.button.pressed.bg.color: " + p.surface_sunken + "\n" +
    "window.active.button.pressed.image.color: " + p.on_band + "\n" +
    "window.active.button.hover.bg: flat solid\n" +
    "window.active.button.hover.bg.color: " + p.surface_raised + "\n" +
    "window.active.button.hover.image.color: " + p.accent + "\n" +
    "window.active.button.disabled.image.color: " + p.text_muted + "\n" +
    "window.active.button.toggled.unpressed.bg: parentrelative\n" +
    "window.active.button.toggled.unpressed.image.color: " + p.on_band + "\n" +
    "window.inactive.title.bg: flat solid\n" +
    "window.inactive.title.bg.color: " + p.surface_sunken + "\n" +
    "window.inactive.label.bg: parentrelative\n" +
    "window.inactive.label.text.color: " + p.text_muted + "\n" +
    "window.inactive.border.color: " + p.hairline + "\n" +
    "window.inactive.button.unpressed.bg: parentrelative\n" +
    "window.inactive.button.unpressed.image.color: " + p.text_muted + "\n" +
    "window.inactive.button.pressed.bg: parentrelative\n" +
    "window.inactive.button.pressed.image.color: " + p.text_secondary + "\n" +
    "window.inactive.button.hover.bg: parentrelative\n" +
    "window.inactive.button.hover.image.color: " + p.text + "\n" +
    "window.inactive.button.disabled.image.color: " + p.hairline + "\n" +
    "window.inactive.button.toggled.unpressed.bg: parentrelative\n" +
    "window.inactive.button.toggled.unpressed.image.color: " + p.text_muted + "\n" +
    "osd.bg: flat solid\n" +
    "osd.bg.color: " + p.surface_raised + "\n" +
    "osd.border.width: 1\n" +
    "osd.border.color: " + p.rule + "\n" +
    "osd.label.bg: parentrelative\n" +
    "osd.label.text.color: " + p.text + "\n" +
    "osd.hilight.bg: flat solid\n" +
    "osd.hilight.bg.color: " + p.accent + "\n" +
    "osd.unhilight.bg: flat solid\n" +
    "osd.unhilight.bg.color: " + p.surface_sunken + "\n"
}

fn replace_ini_section(text, section, body) {
    let header = "[" + section + "]";
    let out = "";
    let skipping = false;
    let replaced = false;
    for line in text.split("\n") {
        let t = trim(line);
        if t.starts_with("[") && t.ends_with("]") {
            if skipping { skipping = false; }
            if t == header {
                out += header + "\n" + body;
                skipping = true;
                replaced = true;
                continue;
            }
        }
        if skipping { continue; }
        out += line + "\n";
    }
    if !replaced {
        if !out.ends_with("\n") { out += "\n"; }
        out += "\n" + header + "\n" + body;
    }
    out
}

fn configure(tree) {
    let os = os_facts::of(PACKAGE_FORMAT);
    let mode = os.appearance;
    let p = look::palette(os, mode);
    let apps = #{ browser: "org.mozilla.firefox-esr.desktop", files: "pcmanfm-qt.desktop", image: "lximage-qt.desktop",
                  pdf: "org.mozilla.firefox-esr.desktop", archive: "lxqt-archiver.desktop", text: "org.xfce.mousepad.desktop" };
    put(tree, "etc/xdg/mimeapps.list", look::mimeapps(apps), 0o644);

    let cursor = "Adwaita";
    if !is_dir(join_path(tree, "usr/share/icons/" + cursor + "/cursors")) { throw "lxqt: the packages lack the cursor theme " + cursor; }
    put(tree, "usr/share/icons/default/index.theme", "[Icon Theme]\nInherits=" + cursor + "\n", 0o644);

    // Selectable Qt palettes so users can pick AcornOS back in LXQt Appearance settings.
    put(tree, "usr/share/lxqt/palettes/AcornOS", palette_ini(p), 0o644);
    put(tree, "usr/share/lxqt/palettes/AcornOSDark", palette_ini(look::palette(os, "dark")), 0o644);
    put(tree, "usr/share/lxqt/palettes/AcornOSLight", palette_ini(look::palette(os, "light")), 0o644);

    // Custom acornos-dark / acornos-light LXQt themes derived from the packaged themes,
    // with wallpaper.cfg so switching LXQt theme switches the wallpaper too.
    for m in ["dark", "light"] {
        let base_dir = join_path(tree, "usr/share/lxqt/themes/" + m);
        if !is_dir(base_dir) { throw "lxqt: the packages lack the LXQt theme " + m; }
        let theme_rel = "usr/share/lxqt/themes/acornos-" + m;
        let theme_dir = join_path(tree, theme_rel);
        copy_tree_into(base_dir, theme_dir);
        let tp = look::palette(os, m);
        let wall = if m == "dark" {
            "/usr/share/wallpapers/AcornOS/contents/images_dark/3840x2160.jpg"
        } else {
            "/usr/share/wallpapers/AcornOS/contents/images/3840x2160.jpg"
        };
        put(tree, theme_rel + "/wallpaper.cfg", "wallpaper=" + wall + "\n", 0o644);
        let panel_qss = theme_rel + "/lxqt-panel.qss";
        if exists(join_path(tree, panel_qss)) {
            put(tree, panel_qss, tree_text(tree, panel_qss) +
                "\n/* AcornOS palette */\n" +
                "LXQtPanel #BackgroundWidget { background: " + tp.surface_sunken + "; color: " + tp.text + "; border-top: 1px solid " + tp.hairline + "; }\n" +
                "QMenu { background: " + tp.surface_raised + "; color: " + tp.text + "; border: 1px solid " + tp.rule + "; }\n" +
                "QMenu::item:selected { background: " + tp.band + "; color: " + tp.on_band + "; }\n", 0o644);
        }
        let notif_qss = theme_rel + "/lxqt-notificationd.qss";
        if exists(join_path(tree, notif_qss)) {
            put(tree, notif_qss, tree_text(tree, notif_qss) +
                "\n/* AcornOS palette */\n" +
                "Notification { background: " + tp.surface_raised + "; color: " + tp.text + "; border: 1px solid " + tp.rule + "; }\n", 0o644);
        }
        let runner_qss = theme_rel + "/lxqt-runner.qss";
        if exists(join_path(tree, runner_qss)) {
            put(tree, runner_qss, tree_text(tree, runner_qss) +
                "\n/* AcornOS palette */\n" +
                "#panel { background: " + tp.surface_raised + "; color: " + tp.text + "; border: 1px solid " + tp.rule + "; }\n", 0o644);
        }
        let leave_qss = theme_rel + "/lxqt-leave.qss";
        if exists(join_path(tree, leave_qss)) {
            put(tree, leave_qss, tree_text(tree, leave_qss) +
                "\n/* AcornOS palette */\n" +
                "QDialog { background: " + tp.surface + "; color: " + tp.text + "; border: 1px solid " + tp.rule + "; }\n", 0o644);
        }
    }

    let conf = tree_text(tree, "usr/share/lxqt/lxqt.conf");
    conf = look::ini_set(conf, "General", "theme", "acornos-" + mode);
    conf = look::ini_set(conf, "General", "icon_theme", look::icon_theme(mode));
    conf = look::ini_set(conf, "Qt", "style", "Fusion");
    for pair in [["window_color", p.surface], ["window_text_color", p.text], ["base_color", p.surface_raised],
                 ["text_color", p.text], ["highlight_color", p.accent], ["highlighted_text_color", p.surface],
                 ["link_color", p.accent], ["link_visited_color", p.highlight],
                 ["tooltip_base_color", p.surface_raised], ["tooltip_text_color", p.text]] {
        conf = look::ini_set(conf, "Palette", pair[0], pair[1]);
    }
    // Lock on suspend (docs/production-readiness-designs/18-hardware-
    // enablement.md): name the locker directly, so xdg-screensaver's probing
    // is out of the path. liblxqt's default would also reach XScreenSaver,
    // but through xdg-screensaver.
    conf = look::ini_set(conf, "Screensaver", "lock_command", "xscreensaver-command -lock");
    put(tree, "etc/xdg/lxqt/lxqt.conf", conf, 0o644);
    let gtk = "[Settings]\ngtk-theme-name=Adwaita\ngtk-icon-theme-name=" + look::icon_theme(mode) + "\ngtk-cursor-theme-name=" + cursor + "\ngtk-font-name=Sans 11\n";
    gtk += "gtk-application-prefer-dark-theme=" + (if mode == "dark" { "true" } else { "false" }) + "\n";
    put(tree, "etc/gtk-3.0/settings.ini", gtk, 0o644);
    put(tree, "etc/gtk-4.0/settings.ini", gtk, 0o644);
    // libadwaita programs (Resources, Document Scanner) read only this setting.
    if mode == "dark" {
        put(tree, "usr/share/glib-2.0/schemas/90_" + os.id + ".gschema.override", "[org.gnome.desktop.interface]\ncolor-scheme='prefer-dark'\n", 0o644);
    }
    // Custom Openbox decoration matching the AcornOS palette (replaces Onyx's
    // light inactive titlebars on dark mode).
    put(tree, "usr/share/themes/AcornOS/openbox-3/themerc", openbox_themerc(p), 0o644);
    let rc = "etc/xdg/openbox/rc.xml";
    let xml = tree_text(tree, rc);
    let theme = xml.index_of("<theme>");
    let open = if theme < 0 { -1 } else { xml.index_of("<name>", theme) };
    let close = if open < 0 { -1 } else { xml.index_of("</name>", open) };
    if close < 0 { throw "lxqt: Openbox's settings name no theme"; }
    put(tree, rc, xml.sub_string(0, open + 6) + "AcornOS" + xml.sub_string(close), 0o644);

    // The OS's mark on the menu button.
    let icon = "usr/share/icons/hicolor/scalable/apps/distributor-logo-" + os.id + ".svg";
    let panel = "etc/xdg/lxqt/panel.conf";
    let text = tree_text(tree, panel);
    if !text.contains("[fancymenu]\n") { throw "lxqt: the panel's settings have no fancymenu button"; }
    text = text.replace("[fancymenu]\n", "[fancymenu]\nownIcon=true\nicon=/" + icon + "\n");
    // Pin Recipe, file manager and browser on the panel (matching Plasma).
    text = replace_ini_section(text, "quicklaunch",
        "alignment=Left\n" +
        "apps\\1\\desktop=/usr/share/applications/org.levitateos.recipe.desktop\n" +
        "apps\\2\\desktop=/usr/share/applications/pcmanfm-qt.desktop\n" +
        "apps\\3\\desktop=/usr/share/applications/org.mozilla.firefox-esr.desktop\n" +
        "apps\\size=3\n" +
        "type=quicklaunch\n");
    // One small CPU meter and one memory meter on the default panel, with the
    // tray indicators: cpuload draws a bare bar (showText=false, the default,
    // made explicit), sysstat a memory graph (data/type and data/source are
    // its real setting names; Memory/memory are its real values for the
    // memory graph). The plug-ins' other settings keep their defaults.
    let plugins = "plugins=fancymenu,desktopswitch,quicklaunch,taskbar,statusnotifier,tray,mount,volume,worldclock,showdesktop";
    if !text.contains(plugins) { throw "lxqt: the panel's settings list other plug-ins"; }
    text = text.replace(plugins, "plugins=fancymenu,desktopswitch,quicklaunch,taskbar,statusnotifier,tray,mount,volume,cpuload,sysstat,worldclock,showdesktop");
    if !text.ends_with("\n") { text += "\n"; }
    text += "\n[cpuload]\nalignment=Right\ntype=cpuload\nshowText=false\nbarWidth=12\n";
    text += "\n[sysstat]\nalignment=Right\ntype=sysstat\ndata\\type=Memory\ndata\\source=memory\n";
    put(tree, panel, text, 0o644);

    for name in ["lxqt-hibernate.desktop", "xscreensaver.desktop"] {
        let path = "usr/share/applications/" + name;
        let entry = tree_text(tree, path);
        if !entry.contains("[Desktop Entry]\n") || entry.contains("\nNoDisplay=") { throw "lxqt: the menu entry " + name + " is not one this recipe can hide"; }
        put(tree, path, entry.replace("[Desktop Entry]\n", "[Desktop Entry]\nNoDisplay=true\n"), 0o644);
    }
    put(tree, "etc/X11/xorg.conf.d/40-touchpad.conf",
        "Section \"InputClass\"\n    Identifier \"touchpad defaults\"\n    MatchIsTouchpad \"on\"\n    Driver \"libinput\"\n    Option \"Tapping\" \"on\"\n    Option \"NaturalScrolling\" \"true\"\nEndSection\n",
        0o644);
    put(tree, "usr/share/polkit-1/rules.d/50-" + os.id + "-desktop.rules", look::desktop_polkit_rules(), 0o644);

    // Lock on suspend, continued: hold logind's delay inhibitor until a
    // second after XScreenSaver has acknowledged the lock, so the screen is
    // blank before the machine sleeps (elogind's InhibitDelayMaxSec is 5 s).
    // Copied whole from the packaged usr/share defaults, which /etc/xdg
    // shadows per key under the session's XDG_CONFIG_DIRS, so every packaged
    // default stays in force.
    let session = tree_text(tree, "usr/share/lxqt/session.conf");
    session = look::ini_set(session, "General", "lock_screen_before_power_actions", "true");
    session = look::ini_set(session, "General", "power_actions_after_lock_delay", "1000");
    put(tree, "etc/xdg/lxqt/session.conf", session, 0o644);

    // The unlock helper stays setuid root the way Alpine ships it: a plain
    // unpack drops the bit, and without it the screen locks and never
    // unlocks. Throws when the file is missing, like the checks above.
    if !exists(join_path(tree, "usr/libexec/xscreensaver/xscreensaver-auth")) { throw "lxqt: the packages lack usr/libexec/xscreensaver/xscreensaver-auth"; }
    target_mode(tree, "usr/libexec/xscreensaver/xscreensaver-auth", 0o4755);

    // The daemon draws nothing itself: xscreensaver-gfx blanks the screen, and
    // without it the desktop stays visible behind the lock. xscreensaver-systemd
    // keeps the screen on while a film plays. Both come with some 300 animations
    // that mode "blank" never runs, so only the four helpers stay.
    let keep = ["xscreensaver-auth", "xscreensaver-gfx", "xscreensaver-gl-visual", "xscreensaver-systemd"];
    for helper in keep {
        if !exists(join_path(tree, "usr/libexec/xscreensaver/" + helper)) { throw "lxqt: the packages lack usr/libexec/xscreensaver/" + helper; }
    }
    for file in glob_list(join_path(tree, "usr/libexec/xscreensaver/*")) {
        if !keep.contains(basename(file)) { rm(file); }
    }
    for file in glob_list(join_path(tree, "usr/share/xscreensaver/config/*.xml")) { rm(file); }

    xscreensaver_defaults(tree, os, p);
    // Ensure xscreensaver has an explicit PAM file before /etc/pam.d/other is
    // locked down to pam_deny.so.
    if !exists(join_path(tree, "etc/pam.d/xscreensaver")) && !exists(join_path(tree, "usr/lib/pam.d/xscreensaver")) {
        put(tree, "etc/pam.d/xscreensaver", "auth       include      base-auth\naccount    include      base-account\n", 0o644);
    }

    put(tree, "etc/xdg/lxqt/lxqt-powermanagement.conf", POWER_CONF, 0o644);
    put(tree, "etc/redshift.conf", REDSHIFT_CONF, 0o644);
    put(tree, "etc/xdg/autostart/rec-clipman.desktop", REC_CLIPMAN_DESKTOP, 0o644);
    put(tree, "usr/libexec/rec-displays", REC_DISPLAYS, 0o755);
    put(tree, "etc/xdg/autostart/rec-displays.desktop", REC_DISPLAYS_DESKTOP, 0o644);
    // No D-Bus activation file ships with it, so it runs from boot.
    enable_service(tree, "", "openrc-settingsd");

    // The keyboard-backlight keys and Orca have no shortcut: the packaged defaults
    // (usr/share/lxqt/globalkeyshortcuts.conf) stop at the monitor keys.
    // The daemon reads every lxqt/globalkeyshortcuts.conf on its config
    // path, including /usr/share under the session, and merges their actions
    // (skipping a file's actions only once the user has their own), so this
    // file holds only the four additions and the packaged ones stay as
    // shipped. Numbered 32-35, past the packaged 1-8 and 30-31, the way
    // upstream numbers late additions.
    put(tree, "etc/xdg/lxqt/globalkeyshortcuts.conf", SHORTCUTS, 0o644);
    // The backlight keys run this, which steps the keyboard backlight through UPower's
    // KbdBacklight interface: the installed bus policy lets any local user
    // call it, so no password and no polkit check. dbus-send is the base
    // dbus package's; upower itself is this group's.
    put(tree, "usr/libexec/rec-kbd-backlight", REC_KBD_BACKLIGHT, 0o755);

    // Guest defaults (docs/reclogin-guest.md): the login screen copies
    // /usr/share/reclogin/guest-home/ into the guest's new home at every
    // guest login. The guest has no password, so a locked screen could never
    // be opened, and a keyring that asks for a password at first use is noise
    // in a session that is thrown away. Plain files nothing else reads:
    // harmless without the login screen.
    //  .xscreensaver (XScreenSaver's `lock` resource): the daemon the session
    //  starts never locks by itself, on idle or before suspend.
    //  .config/lxqt/session.conf (liblxqt's `lock_command`, which lxqt-leave,
    //  the lock shortcut and the power manager run): a command that does
    //  nothing, so the desktop's own "Lock screen" does not lock.
    //  .local/share/keyrings/login.keyring: an empty keyring without a
    //  password (gnome-keyring's plain-text format), so the first use finds
    //  the default keyring and does not ask to create one.
    let guest = "usr/share/reclogin/guest-home/";
    put(tree, guest + ".xscreensaver", "lock:\t\tFalse\nlockTimeout:\t0:00:00\n", 0o644);
    put(tree, guest + ".config/lxqt/session.conf", "[General]\nlock_command=true\n", 0o644);
    put(tree, guest + ".local/share/keyrings/login.keyring", "[keyring]\ndisplay-name=Login\nctime=0\nmtime=0\nlock-on-idle=false\nlock-after=false\n", 0o644);
}
