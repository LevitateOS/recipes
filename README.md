# LevitateOS recipes

The official collection of software for [Recipe](https://github.com/LevitateOS/recipe), the package manager of LevitateOS, EmberOS, AcornOS and AcornOCI. It has command-line tools (ripgrep, fd, jq, gh), development tools, browsers, office programs, coding agents (Codex, Claude Code, OpenCode), and the parts the desktops are made of (Plasma, LXQt, sound, printing).

Each `NAME.rhai` is one readable file: where the program comes from, what it may use, and what it installs. Every download is pinned by its checksum (for a group of distribution packages, in `NAME.pins` beside the recipe). You can read a recipe before you install it, and change it when you need something else.

## Use

LevitateOS, EmberOS, AcornOS and AcornOCI have this source already:

```sh
recipe list
recipe info ripgrep
recipe install ripgrep     # for yourself; works at once, no root needed
recipe update ripgrep
recipe remove ripgrep
```

On another x86_64 Linux, [install Recipe](https://github.com/LevitateOS/recipe#install) and, if `recipe source list` does not show `levitate`, add it:

```sh
recipe source add https://github.com/LevitateOS/recipes --branch master
```

Parts of the system, such as printing or the desktop, are installed for the whole computer with `sudo recipe --system install NAME`. On a computer with two root partitions, A and B, they go into the one that is not running and are active when you start it.

Not every recipe runs everywhere: `recipe info NAME` says which C library and which systems it is made for, and Recipe refuses to install one this computer does not fit. Most programs built for glibc, for example, do not run on AcornOS, which uses musl.

## Licences of the programs

This repository holds recipes, not programs. Recipe downloads each program when you install it and checks it against the recipe's checksum. `license` in a recipe is the program's own licence. Some are proprietary, such as Chrome, Steam, Spotify and Claude Code: the recipe says so, and their makers' terms apply to you.

## How it is used

Recipe does not clone this repository. It fetches [`index.json`](index.json),
which lists every recipe with what a front end shows about it and the SHA-256
and size of each of its files. A recipe's files are downloaded when it is
installed, at the commit the index names, and checked against the index. A
file that differs stops the install before anything runs.

An image carries a copy of this repository at the commit it was built from, so
the recipes in it install without a network until a newer index is fetched.

## Changing a recipe

1. Edit or add `NAME.rhai`, following the
   [specification and authoring guide](https://github.com/LevitateOS/recipe/blob/master/WRITING_RECIPES.md).
   `recipe info ./NAME.rhai` checks that it compiles.
2. Commit.
3. Run `recipe index` here and commit `index.json`: this gives the recipes to
   every computer. Not while the pins of the next system release wait here:
   they are for its base, and the index follows when it is published
   (LevitateOS repository, `docs/release-runbook.md`, sections 3 and 10).

`recipe index` refuses a recipe that cannot be read and a file that is not
committed. Recipe fetches every file at the commit the index names; the Index
check fails when the index is not right for that commit.

## Layout

- One flat folder. A recipe's `name` equals its file name.
- Every `.rhai` file is a recipe on its own, with `const RECIPE_API = 1;`,
  `NEEDS` and an `ABOUT` block. Most state their sources and files as
  declarations (`SOURCES`, `FILES`, `PACKAGES`) and have no code. User programs
  publish a directory output named `package` holding regular `bin/COMMAND` and
  `share/PATH` files.
- Build tools publish `tools` instead, are named only under `build_deps`, and
  are never activated into a profile. Their `ABOUT.kind` is `library` so a
  front end hides them until asked. All systems use the same glibc build
  image; these tools run there, independently of the host C library.
- Files beside a recipe that share its name belong to it and are fetched with
  it: `NAME.svg` is its icon, `NAME.pins` the pinned packages of a group
  (written only by the generator, never by hand).
- Paths such as `docs/...` and `tools/...`, and the command
  `cargo xtask base groups` in the comments, belong to the
  [LevitateOS repository](https://github.com/LevitateOS/LevitateOS), which this
  repository is a part of. The command writes most `NAME.pins` files.
- [`repo.toml`](repo.toml) is what this source says about itself.
- [`generators/`](generators) holds scripts that write pinned parts of a
  recipe, not recipes: `desktop-runtime-pins.py` regenerates the Fedora pins
  of [desktop-runtime](desktop-runtime.rhai) (`--check` only reports; its RPM
  cache is `~/.cache/levitate-pins/rpms`, never the checkout),
  `check-upstream-signatures.py` downloads the hand-made pins of codecs,
  steam and antigravity again and checks each digest and upstream's signature
  chain (run it after changing one of those pins), `check-closure.sh`
  checks a published sdk with the host's `readelf`, and `check-licences.sh`
  (run by CI) checks that every recipe without pins whose `ABOUT.license`
  does not start with `proprietary` installs its licence texts under
  `share/licenses/NAME/`, as [eza](eza.rhai) does, unless
  `licence-exempt.txt` names it with the reason. The public keys these
  scripts check with are in `generators/keys/`.
- A recipe runs without defines the OS builder would have to pass. The recipes
  that build the OS images are not here; they are in the builder.

To work on recipes with Recipe reading this checkout as it is, edits included:

```sh
recipe source add --path .
```

## Licence

The recipe files, pins, generators and index are MIT OR Apache-2.0, at your
choice: [LICENSE-MIT](LICENSE-MIT), [LICENSE-APACHE](LICENSE-APACHE). This
covers every commit, including those made before these files existed. The
`license` field inside a recipe is the licence of the program it installs, not
of the recipe.
