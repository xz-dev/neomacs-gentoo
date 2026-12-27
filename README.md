# neomacs-gentoo

Gentoo overlay for [Neomacs](https://github.com/eval-exec/neomacs), a
GPU-powered Emacs fork written in Rust. Install `app-editors/neomacs` to run
`neomacs` directly. Install `app-editors/emacs:0.0-neomacs` instead to also
satisfy Emacs dependencies and register Neomacs with `eselect emacs`.

Experimental: Neomacs is alpha software, not a drop-in GNU Emacs substitute.
If you already use GNU Emacs, you can keep it for rollback.

## Versions and platforms

The main package follows [Neomacs releases](https://github.com/eval-exec/neomacs/releases).
The compatibility package uses the Emacs version that Neomacs reports to Lisp.

| Channel | Neomacs | Emacs compatibility |
| --- | --- | --- |
| Release | `neomacs-0.0.23:0.0` | `emacs-31.1:0.0-neomacs` |
| Live | `neomacs-9999:0.0` | `emacs-31.1.9999:0.0-neomacs` |

The Linux targets match the [upstream Docker matrix](https://github.com/eval-exec/neomacs/blob/v0.0.23/.github/workflows/docker-release.yml).
Both release packages use testing keywords. Live builds require explicit opt-in.

| CPU | Docker | Gentoo keyword |
| --- | --- | --- |
| x86_64 | `linux/amd64` | `~amd64` |
| aarch64 | `linux/arm64` | `~arm64` |

## Use

```sh
# add the overlay
eselect repository add neomacs-gentoo git https://github.com/xz-dev/neomacs-gentoo.git
emaint sync -r neomacs-gentoo
```

### Release (default)

For release builds, remove any broader `**` entries such as
`app-editors/neomacs **`. They also enable the live version. On stable Gentoo,
add the first line below to `package.accept_keywords`. Add the second line
for Emacs compatibility. On arm64, replace `~amd64` with `~arm64`.

```text
app-editors/neomacs:0.0::neomacs-gentoo ~amd64
app-editors/emacs:0.0-neomacs::neomacs-gentoo ~amd64
```

**Neomacs only:** Portage can select a newer GNU Emacs revision for
`emacs-common` even when you request the Neomacs slot. To prevent this, add
`app-editors/emacs::gentoo` to `package.mask` before installing the compatibility
package. This also blocks GNU Emacs updates from Gentoo. Skip the mask if you
want both editors. Standalone Neomacs needs no mask.

Choose one install command:

```sh
# Standalone: does not change /usr/bin/emacs
emerge -av app-editors/neomacs:0.0::neomacs-gentoo

# Or: preview the compatibility install, then confirm the package list
emerge -avt app-editors/emacs:0.0-neomacs::neomacs-gentoo
```

The compatibility package preserves an existing selection. To switch:

```sh
eselect emacs list
eselect emacs set emacs-0.0-neomacs
```

To revert, run `eselect emacs set emacs-31` if GNU Emacs 31 is installed.

**Migrating from `31.1_p…`:** sync the overlay and let Portage apply the slot
moves (`:0` to `:0.0` and `:31-neomacs` to `:0.0-neomacs`). Review any local
slot pins. Portage reports a one-time downgrade because the new version
numbers sort below the old snapshots. Use the release command above without
`--update`. If you have the compatibility package, request `emacs:0.0-neomacs`,
not just Neomacs. The old compatibility package pins its runtime version.
Set `jit`, `terminal` and `video` alike on both packages if you override them.

### Live (opt-in)

Both channels use the same slots. Switching replaces the installed pair, not
GNU Emacs. This overlay supplies both packages without `gentoo-zh`.

Add these exact entries to `package.accept_keywords` for live builds:

```text
=app-editors/neomacs-9999::neomacs-gentoo **
=app-editors/emacs-31.1.9999::neomacs-gentoo **
```

```sh
# With compatibility: the single command selects both live packages.
emerge -av =app-editors/emacs-31.1.9999::neomacs-gentoo

# Or, standalone only: the first keyword entry is sufficient.
emerge -av =app-editors/neomacs-9999::neomacs-gentoo
```

To return to releases, remove the two `**` entries, keep the release keywords
and rerun the corresponding release command. Check the proposed downgrade.
Switching channels does not require changing the `eselect` target.

## What gets installed

- `app-editors/neomacs` installs `/usr/bin/neomacs`, the desktop entry and
  icon, `/usr/libexec/neomacs/{neomacs,neomacs.pdump}` and
  `/usr/share/neomacs/{etc,info,lisp}`. The launcher sets `NEOMACS_RUNTIME_ROOT`
  and loads Gentoo site-lisp when present.
- `app-editors/emacs:0.0-neomacs` adds only `/usr/bin/emacs-0.0-neomacs`, a
  relative symlink to `neomacs`. It depends on `emacs-common` for site-lisp
  and `eselect-emacs` for `/usr/bin/emacs`.

## Known gaps

- `imagemagick` image loading is unimplemented upstream → consumers needing
  `app-editors/emacs[imagemagick]` will not resolve.
- `emacsclient` / `etags` / `ctags` / `ebrowse` are not provided; selecting
  neomacs drops the generic `/usr/bin/emacsclient` symlink until you re-select
  a GNU slot.

## Layout

- `app-editors/neomacs/` — the self-contained `9999` template and generated releases.
- `scripts/generate-release.sh` — generates a pinned runtime ebuild from the
  template and upstream `Cargo.lock`. Only maintainers need this script.
- `app-editors/emacs/` — version and USE dependencies for both channels.
- `eclass/neomacs-compat.eclass` — shared symlink and eselect hooks.
- `DESIGN.md` — why it's built this way (dependency model, eselect/site-lisp
  mechanics, experiments, publish flow). Read it before changing the ebuild.
- `AGENTS.md` — maintainer runbook for AI agents.
