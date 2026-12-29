const RECIPE_API = 1;
// firefox: a Recipe group, installed into the system root (`recipe --system install firefox`)
// with a receipt, so it can be removed or replaced like any other recipe. It is
// a share of the packages the OS images shipped burned in until now: the same
// builds, pinned to the base and desktop locks of each OS.
//
// Hand-written: ABOUT, the seeds per C library, the accounts and the groups it
// needs (deps). Generated: firefox.pins beside this file (the pinned packages and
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

import "os-facts.rhai" as os_facts;

const ABOUT = #{
    kind: "app",
    category: "web",
    libc: ["glibc", "musl"],
    systems: ["levitateos", "acornos", "bloodloss"],
    details: "Firefox, Mozilla's web browser, as the distribution builds it: Fedora's build on LevitateOS, Alpine's long-term (ESR) build on AcornOS, whose menu entry is \"Firefox ESR\". ESR starts with a new profile; the profile of the earlier Firefox stays in ~/.mozilla, but the older ESR cannot open it.",
    homepage: "https://www.firefox.com",
    license: "MPL-2.0",
    adds: #{ programs: ["firefox"], menu: ["Firefox"] },
    steps: #{
        download: "Takes each pinned package by its SHA-256, from the install medium's cache, the distribution's mirror or the LevitateOS mirror.",
        install: "Unpacks the packages natively into one system tree, without running their scripts, and writes it into the system root with a receipt.",
    },
    keeps: [],
};

const PACKAGE = #{ name: "firefox", description: "The Firefox web browser" };   // version: firefox.pins

// What this group installs, by name; the generator adds what they need.
// glibc: LevitateOS (Fedora 45). musl: AcornOS (Alpine 3.25).
const PACKAGES = #{
    glibc: ["firefox"],
    musl:  ["firefox-esr", "p11-kit-trust"],   // Alpine 3.25's `firefox` gets no more security fixes; p11-kit-trust: configure
};

let deps = ["desktop-libs"];

// Firefox as the OS's browser (the OS builder's `browser`, moved here): the
// distribution it names is the OS (distribution.ini), the packaged default
// preferences keep everything but the distribution's start page and pinned
// new-tab sites (renamed for the OS), and a policy turns off telemetry,
// studies, the first-run and what's-new pages and the browser's own updater
// (Recipe updates it), and gives one toolbar bookmark: the OS's website, named
// after the OS, where it has one. No page of ours opens at start.
fn configure(tree) {
    let os = if HOST_OS_ID != () { os_facts::of_os(HOST_OS_ID) } else { os_facts::of(PACKAGE_FORMAT) };
    let dir = if PACKAGE_FORMAT == "rpm" { "usr/lib64/firefox/" } else { "usr/lib/firefox-esr/" };
    // Alpine's ESR names its command firefox-esr: `firefox` is it, as on LevitateOS.
    if PACKAGE_FORMAT == "apk" {
        if exists(join_path(tree, "usr/bin/firefox")) { throw "firefox: firefox-esr now ships /usr/bin/firefox itself"; }
        put_link(tree, "usr/bin/firefox", "firefox-esr");
    }
    tree_text(tree, dir + "distribution/distribution.ini");
    put(tree, dir + "distribution/distribution.ini",
        "[Global]\nid=" + os.id + "\nversion=1.0\nabout=Mozilla Firefox for " + os.name + "\n\n[Preferences]\napp.distributor=" + os.id + "\napp.distributor.channel=" + os.id + "\n",
        0o644);
    let prefs = dir + "browser/defaults/preferences/";
    let packaged = if PACKAGE_FORMAT == "rpm" { "firefox-redhat-default-prefs.js" } else { "vendor.js" };
    let text = "";
    for line in tree_text(tree, prefs + packaged).split("\n") {
        if line.contains("browser.startup.homepage") || line.contains("browser.newtabpage.pinned") { continue; }
        text += line + "\n";
    }
    rm(join_path(tree, prefs + packaged));
    put(tree, prefs + os.id + "-default-prefs.js", text, 0o644);
    let policies = "{\n  \"policies\": {\n";
    policies += "    \"DisableTelemetry\": true,\n    \"DisableFirefoxStudies\": true,\n    \"DisableAppUpdate\": true,\n";
    policies += "    \"DontCheckDefaultBrowser\": true,\n    \"OverrideFirstRunPage\": \"\",\n    \"OverridePostUpdatePage\": \"\",\n";
    policies += "    \"NoDefaultBookmarks\": true,\n";
    // Fedora's Firefox trusts the certificates the administrator adds to the
    // system; Alpine's has only its own list. This module reads the system's
    // (/etc/ssl/certs/ca-certificates.crt), so Firefox trusts them here too.
    if PACKAGE_FORMAT == "apk" {
        let trust = "usr/lib/pkcs11/p11-kit-trust.so";
        if !exists(join_path(tree, trust)) { throw "firefox: the packages lack " + trust; }
        policies += "    \"SecurityDevices\": {\"Add\": {\"System certificates\": \"/" + trust + "\"}},\n";
    }
    // The OS's website is a toolbar bookmark, never a start page: Firefox opens no
    // page of ours by itself. An OS without a website gets no bookmark.
    if os.home_url != "" {
        policies += "    \"Bookmarks\": [{\"Title\": \"" + os.name + "\", \"URL\": \"" + os.home_url + "\", \"Placement\": \"toolbar\"}],\n";
    }
    policies += "    \"UserMessaging\": {\"ExtensionRecommendations\": false, \"FeatureRecommendations\": false, \"MoreFromMozilla\": false, \"SkipOnboarding\": true}\n";
    policies += "  }\n}\n";
    put(tree, dir + "distribution/policies.json", policies, 0o644);
}
