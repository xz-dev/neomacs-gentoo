# neomacs-gentoo

Gentoo overlay for [Neomacs](https://github.com/eval-exec/neomacs), a
GPU-powered Emacs fork written in Rust.

Experimental: Neomacs is alpha software, not a drop-in GNU Emacs substitute.
If you already use GNU Emacs, you can keep it for rollback.

## Installation

Add the overlay, then choose one of the two installation options.

```sh
eselect repository add neomacs-gentoo git https://github.com/xz-dev/neomacs-gentoo.git
emaint sync -r neomacs-gentoo
```

### Standalone installation

Run `neomacs` directly. This does not change `/usr/bin/emacs`.

```sh
emerge --ask app-editors/neomacs::neomacs-gentoo
```

### Install with Emacs compatibility

This installs Neomacs, satisfies Emacs package dependencies and registers
Neomacs with `eselect emacs`.

```sh
emerge -avt app-editors/emacs::neomacs-gentoo
```

The compatibility package preserves an existing selection. To switch:

```sh
eselect emacs list
eselect emacs set emacs-0.0-neomacs
```

To revert, run `eselect emacs set emacs-31` if GNU Emacs 31 is installed.

## Supported platforms

The Linux targets match the [upstream Docker matrix](https://github.com/eval-exec/neomacs/blob/main/.github/workflows/docker-release.yml).
Both release packages use testing keywords. Live builds require explicit opt-in.

| CPU | Docker | Gentoo keyword |
| --- | --- | --- |
| x86_64 | `linux/amd64` | `~amd64` |
| aarch64 | `linux/arm64` | `~arm64` |

## What gets installed

- `app-editors/neomacs` installs `/usr/bin/neomacs`, the desktop entry and
  icon, `/usr/libexec/neomacs/{neomacs,neomacs.pdump}` and
  `/usr/share/neomacs/{etc,info,lisp}`. The launcher sets `NEOMACS_RUNTIME_ROOT`
  and loads Gentoo site-lisp when present.
- `app-editors/emacs` adds only a versioned symlink to `neomacs`. It depends
  on `emacs-common` for site-lisp and `eselect-emacs` for `/usr/bin/emacs`.

## Known gaps

- `imagemagick` image loading is unimplemented upstream → consumers needing
  `app-editors/emacs[imagemagick]` will not resolve.
- `emacsclient` / `etags` / `ctags` / `ebrowse` are not provided; selecting
  neomacs drops the generic `/usr/bin/emacsclient` symlink until you re-select
  a GNU slot.

## Layout

- `app-editors/neomacs/` — the self-contained live ebuild and generated releases.
- `scripts/generate-release.sh` — generates a pinned runtime ebuild from the
  template and upstream `Cargo.lock`. Only maintainers need this script.
- `app-editors/emacs/` — version and USE dependencies for both channels.
- `eclass/neomacs-compat.eclass` — shared symlink and eselect hooks.
- `DESIGN.md` — why it's built this way (dependency model, eselect/site-lisp
  mechanics, experiments, publish flow). Read it before changing the ebuild.
- `AGENTS.md` — maintainer runbook for AI agents.
