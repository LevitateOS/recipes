// os-facts.rhai: written by `cargo xtask base groups`; do not edit.
// What a recipe needs to know about the system it is installed into (its name,
// website, desktop and palettes), from each variant's distro.toml (identity,
// profile, look). `of_os(os_id)` looks up any variant by its os-release ID;
// `of(format)` takes PACKAGE_FORMAT (`rpm` or `apk`) for desktop recipes
// only (`rpm` is LevitateOS, `apk` is AcornOS): headless variants share
// the `rpm` format, so EmberOS callers must use `of_os("emberos")`.

fn of_os(os_id) {
    // AcornOS: distro/variants/acorn/distro.toml
    if os_id == "acornos" {
        return #{
            id: "acornos",
            name: "AcornOS",
            home_url: "https://levitateos.org/acorn/",
            desktop: "lxqt",
            appearance: "dark",
            light: #{
            surface: "#E6DFCF",
            surface_raised: "#EFE9DB",
            surface_sunken: "#D9D1BE",
            text: "#241A12",
            text_secondary: "#54483C",
            text_muted: "#6B5D4F",
            rule: "#C2B8A2",
            hairline: "#D0C7B3",
            accent: "#644532",
            highlight: "#214438",
            band: "#644532",
            on_band: "#F2EEE4",
            ok: "#2F6B3F",
            warn: "#7F5200",
            bad: "#B22F27",
        },
            dark: #{
            surface: "#1F1711",
            surface_raised: "#2B2019",
            surface_sunken: "#150F0A",
            text: "#F2EEE4",
            text_secondary: "#CDBFAE",
            text_muted: "#A89886",
            rule: "#4D3D30",
            hairline: "#382B21",
            accent: "#E4CBA6",
            highlight: "#C7D9BA",
            band: "#644532",
            on_band: "#F2EEE4",
            ok: "#A9CF9A",
            warn: "#F0B866",
            bad: "#F0A497",
        },
        };
    }
    // BLOODLOSS: distro/variants/bloodloss/distro.toml
    if os_id == "bloodloss" {
        return #{
            id: "bloodloss",
            name: "BLOODLOSS",
            home_url: "https://levitateos.org",
            desktop: "plasma",
            appearance: "dark",
            light: #{
            surface: "#F1EEEA",
            surface_raised: "#FAF8F5",
            surface_sunken: "#E3DDD6",
            text: "#0A0909",
            text_secondary: "#3B3533",
            text_muted: "#6E6763",
            rule: "#C9C4BF",
            hairline: "#DDD7D1",
            accent: "#0A0909",
            highlight: "#C81D38",
            band: "#0A0909",
            on_band: "#F1EEEA",
            ok: "#3D5E31",
            warn: "#8C5D00",
            bad: "#B31932",
        },
            dark: #{
            surface: "#0A0909",
            surface_raised: "#141111",
            surface_sunken: "#1B1615",
            text: "#F1EEEA",
            text_secondary: "#C9C4BF",
            text_muted: "#99938E",
            rule: "#3B3533",
            hairline: "#3B3533",
            accent: "#F1EEEA",
            highlight: "#E82F4A",
            band: "#0A0909",
            on_band: "#F1EEEA",
            ok: "#9DB08A",
            warn: "#D9B26A",
            bad: "#FF4A60",
        },
        };
    }
    // EmberOS: distro/variants/ember/distro.toml
    if os_id == "emberos" {
        return #{
            id: "emberos",
            name: "EmberOS",
            home_url: "https://levitateos.org/ember/",
            desktop: "none",
            appearance: "dark",
            light: #{
            surface: "#E6DBDA",
            surface_raised: "#EFE6E5",
            surface_sunken: "#D9CBC9",
            text: "#241416",
            text_secondary: "#543E40",
            text_muted: "#6E5558",
            rule: "#C2AFAF",
            hairline: "#D1C2C1",
            accent: "#6D282E",
            highlight: "#214438",
            band: "#6D282E",
            on_band: "#F2EEE4",
            ok: "#2F6B3F",
            warn: "#7F5200",
            bad: "#B22F27",
        },
            dark: #{
            surface: "#1E1314",
            surface_raised: "#2A1B1D",
            surface_sunken: "#140C0D",
            text: "#F2EEE4",
            text_secondary: "#D0BEBE",
            text_muted: "#A89294",
            rule: "#4F383B",
            hairline: "#3A2729",
            accent: "#E4C0BE",
            highlight: "#C7D9BA",
            band: "#6D282E",
            on_band: "#F2EEE4",
            ok: "#A9CF9A",
            warn: "#F0B866",
            bad: "#F0A497",
        },
        };
    }
    // LevitateOS: distro/variants/levitate/distro.toml
    if os_id == "levitateos" {
        return #{
            id: "levitateos",
            name: "LevitateOS",
            home_url: "https://levitateos.org",
            desktop: "plasma",
            appearance: "dark",
            light: #{
            surface: "#DDE2D2",
            surface_raised: "#E8ECDF",
            surface_sunken: "#CFD6C3",
            text: "#14221A",
            text_secondary: "#465047",
            text_muted: "#5C6459",
            rule: "#AEB8A4",
            hairline: "#C6CDB9",
            accent: "#214438",
            highlight: "#644532",
            band: "#214438",
            on_band: "#F2EEE4",
            ok: "#2F6B3F",
            warn: "#7F5200",
            bad: "#B22F27",
        },
            dark: #{
            surface: "#14221A",
            surface_raised: "#1D2D24",
            surface_sunken: "#0D1711",
            text: "#F2EEE4",
            text_secondary: "#BAC5B7",
            text_muted: "#9AA89D",
            rule: "#3A4B40",
            hairline: "#2A3B31",
            accent: "#C7D9BA",
            highlight: "#E4CBA6",
            band: "#214438",
            on_band: "#F2EEE4",
            ok: "#A9CF9A",
            warn: "#F0B866",
            bad: "#F0A497",
        },
        };
    }
    throw "os-facts.rhai: no facts for os id " + os_id;
}

fn of(format) {
    if format == "apk" { return of_os("acornos"); }
    if format == "rpm" { return of_os("levitateos"); }
    return of_os(format);
}
