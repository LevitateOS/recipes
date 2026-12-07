# LevitateOS recipes

The official source of software for LevitateOS and AcornOS: what a person
chooses and manages themselves, apart from the OS image. Each `NAME.rhai` is a
recipe that [Recipe](https://github.com/LevitateOS/recipe) runs and installs
into a profile. A recipe that starts no program runs on the host, confined; any
other runs inside a Ginux domain, with only the network and files its `NEEDS`
declare. [ripgrep](ripgrep.rhai) is the first.

The systems ship this source, so nothing needs adding there:

```sh
recipe list
sudo recipe install ripgrep
sudo recipe update ripgrep   # installs the version the recipe names
sudo recipe remove ripgrep
```

On an A/B system, `sudo recipe install` is system scope: it writes into the
unlocked other root, and the software is active when that root is booted. A
recipe whose `ABOUT.libc` this system's C library cannot run is refused at install
(`recipe list --json` says `runs_here: false` and why); on AcornOS (musl) that
is every recipe built for glibc.

Elsewhere, add it once:

```sh
recipe source add https://github.com/LevitateOS/recipes --branch master
```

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
3. Run `recipe index` here and commit `index.json`.

`recipe index` refuses a recipe that cannot be read and a file that is not
committed. A push whose index is behind the recipes fails the Index check.

## Layout

- One flat folder. A recipe's `name` equals its file name.
- Every `.rhai` file is a recipe on its own, with `const RECIPE_API = 1;`,
  `NEEDS` and an `ABOUT` block. Most state their sources and files as
  declarations (`SOURCES`, `FILES`, `PACKAGES`) and have no code. User programs
  publish a directory output named `package` holding regular `bin/COMMAND` and
  `share/PATH` files.
- Build tools publish `tools` instead, are named only under `build_deps`, and
  are never activated into a profile. Their `ABOUT.kind` is `library` so a
  front end hides them until asked. Both OS variants use the same glibc build
  image; these tools run there, independently of the host C library.
- Files beside a recipe that share its name belong to it and are fetched with
  it: `NAME.svg` is its icon, `NAME.pins` the pinned packages of a group
  (written only by the generator, never by hand).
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
option (`LICENSE-MIT`, `LICENSE-APACHE`). This covers every commit, including
those made before these files existed. The `license` field inside a recipe is
the licence of the program it installs, not of the recipe.
