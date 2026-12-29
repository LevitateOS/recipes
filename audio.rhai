const RECIPE_API = 1;
// audio: a Recipe group, installed into the system root (`recipe --system install audio`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a share of the packages the OS images shipped burned in until now: the same
// builds, pinned to the base and desktop locks of each OS.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: audio.pins beside this file (the pinned packages and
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
    details: "PipeWire with WirePlumber as its session manager, and the PulseAudio and ALSA routes into it, so every program's sound plays.",
    homepage: "https://pipewire.org",
    license: "MIT AND LGPL-2.1-or-later",
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "audio", description: "Sound: PipeWire and WirePlumber" };   // version: audio.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine 3.25).
// rtkit: gives PipeWire real-time priority, for every user and the guest. Fedora's
// pipewire brings it; Alpine's does not.
const PACKAGES = #{
    glibc: ["pipewire", "pipewire-pulseaudio", "pipewire-alsa", "wireplumber"],
    musl:  ["pipewire", "pipewire-pulse", "pipewire-alsa", "wireplumber", "rtkit"],
};

// Accounts the packages' files or daemons need that their own
// usr/lib/sysusers.d does not make (sysusers.d `g`/`u` lines). Fedora packages
// ship sysusers.d files; Alpine packages make theirs in install scripts, which
// never run, so the AcornOS lines are written here from those scripts.
const ACCOUNTS = #{ musl: ["g pipewire -"] };

let deps = ["desktop-libs"];

// The per-session sound starter (AcornOS only, above): pipewire first, then
// wireplumber and pipewire-pulse once its socket exists, then watch the three
// and stop them all when one dies, so the session restarts the set together.
// Busybox sh only. One instance per user: a second one for the same user
// exits (a stale lock from a killed launcher is cleared through its pid).
const REC_AUDIO_SESSION = `#!/bin/sh
set -u
RUNTIME=$(printenv XDG_RUNTIME_DIR)
if [ -z "$RUNTIME" ]; then RUNTIME="/run/user/$(id -u)"; fi
LOCK="$RUNTIME/rec-audio-session.lock"
take() {
    (set -o noclobber; echo "$$" >"$LOCK") 2>/dev/null
}
if ! take; then
    OLD=$(cat "$LOCK" 2>/dev/null)
    case "$OLD" in ''|*[!0-9]*) OLD="";; esac
    if [ -n "$OLD" ] && kill -0 "$OLD" 2>/dev/null; then exit 0; fi
    rm -f "$LOCK" 2>/dev/null
    take || exit 0
fi
FIFO="$RUNTIME/rec-audio-session.$$.fifo"
P1=""
P2=""
P3=""
stop() {
    [ -n "$P1" ] && kill "$P1" 2>/dev/null
    [ -n "$P2" ] && kill "$P2" 2>/dev/null
    [ -n "$P3" ] && kill "$P3" 2>/dev/null
    exec 3>&- 2>/dev/null || true
    rm -f "$FIFO" "$LOCK" 2>/dev/null
}
trap 'stop; exit 0' TERM INT HUP
rm -f "$FIFO"
mkfifo "$FIFO" || { stop; exit 1; }
exec 3<>"$FIFO"
( trap 'kill "$C" 2>/dev/null' TERM INT; /usr/bin/pipewire & C="$!"; wait "$C"; printf '\n' >&3 ) & P1="$!"
i=0
while [ ! -S "$RUNTIME/pipewire-0" ] && [ "$i" -lt 500 ]; do sleep 0.02; i=$((i + 1)); done
if ! kill -0 "$P1" 2>/dev/null; then stop; exit 1; fi
( trap 'kill "$C" 2>/dev/null' TERM INT; /usr/bin/wireplumber & C="$!"; wait "$C"; printf '\n' >&3 ) & P2="$!"
( trap 'kill "$C" 2>/dev/null' TERM INT; /usr/bin/pipewire-pulse & C="$!"; wait "$C"; printf '\n' >&3 ) & P3="$!"
read -r _ <&3
stop
exit 1
`;

// What the session starts: the launcher above, supervised as an LXQt module.
const REC_AUDIO_DESKTOP = `[Desktop Entry]
Type=Application
Name=Sound
Comment=Starts PipeWire sound for this session
TryExec=/usr/libexec/rec-audio-session
Exec=/usr/libexec/rec-audio-session
OnlyShowIn=LXQt;
X-LXQt-Module=true
`;

fn configure(tree) {
    if PACKAGE_FORMAT == "apk" {
        // Alpine ships PipeWire only as OpenRC user services
        // (etc/user/init.d/...) that nothing enables, and OpenRC user
        // services do not run in an LXQt session on their own. An autostart
        // entry with X-LXQt-Module=true makes lxqt-session supervise the
        // launcher: start it in every LXQt session (the guest's included),
        // restart it when it dies (until it crashes too often), and stop it
        // at logout (this, and the panel and the shortcut daemon, are the
        // packaged autostart files that carry the key). OnlyShowIn keeps it
        // in LXQt, whose session management it relies on.
        put(tree, "usr/libexec/rec-audio-session", REC_AUDIO_SESSION, 0o755);
        put(tree, "etc/xdg/autostart/rec-audio-session.desktop", REC_AUDIO_DESKTOP, 0o644);
        // Enable rtkit on OpenRC if its init script is present so PipeWire
        // gets real-time priority without relying on systemd D-Bus activation.
        for svc in ["rtkit-daemon", "rtkit"] {
            if exists(join_path(tree, "etc/init.d/" + svc)) {
                enable_service(tree, "", svc);
                put(tree, "etc/conf.d/" + svc, "rc_after=\"reclogin\"\n", 0o644);
                break;
            }
        }
        return;
    }
    if PACKAGE_FORMAT != "rpm" { return; }
    let units = "/usr/lib/systemd/user/";
    for unit in ["pipewire.socket", "pipewire-pulse.socket", "wireplumber.service"] { tree_text(tree, units.sub_string(1) + unit); }
    put_link(tree, "etc/systemd/user/sockets.target.wants/pipewire.socket", units + "pipewire.socket");
    put_link(tree, "etc/systemd/user/sockets.target.wants/pipewire-pulse.socket", units + "pipewire-pulse.socket");
    put_link(tree, "etc/systemd/user/pipewire.service.wants/wireplumber.service", units + "wireplumber.service");
    put_link(tree, "etc/systemd/user/pipewire-session-manager.service", units + "wireplumber.service");
}
