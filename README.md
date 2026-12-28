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

Run `neomacs` directly, or use `neomacsclient` to connect to a running
server. This does not change `/usr/bin/emacs` or `/usr/bin/emacsclient`.

```sh
emerge --ask app-editors/neomacs:0.0::neomacs-gentoo
```

### Install with Emacs compatibility

This installs Neomacs, satisfies Emacs package dependencies and registers
Neomacs with `eselect emacs`.

```sh
emerge -avt app-editors/emacs:0.0-neomacs::neomacs-gentoo
```

The compatibility package preserves an existing selection. To switch:

```sh
eselect emacs list
eselect emacs set emacs-0.0-neomacs
```

To revert, run `eselect emacs set emacs-31` if GNU Emacs 31 is installed.

## Parallel installations

Each release series has its own slot. Live builds use a separate `-vcs`
slot. To install live alongside the release, first add these exact entries
to `package.accept_keywords` (omit the second for standalone use):

```text
=app-editors/neomacs-9999::neomacs-gentoo **
=app-editors/emacs-31.1.9999::neomacs-gentoo **
```

```sh
emerge -avt app-editors/emacs:0.0-vcs-neomacs::neomacs-gentoo
eselect emacs set emacs-0.0-vcs-neomacs
```

`eselect emacs` switches `emacs` and `emacsclient` together. It leaves
`neomacs` and `neomacsclient` alone. To run a specific slot directly, use
`neomacs-0.0` or `neomacs-0.0-vcs` and the corresponding `neomacsclient-…`.
Installing another slot preserves a working default.

If you used live before the split, explicitly rebuild **both** packages.
Portage can move the installed slot without installing the new paths:

```sh
emerge -av1 app-editors/neomacs:0.0-vcs::neomacs-gentoo \
  app-editors/emacs:0.0-vcs-neomacs::neomacs-gentoo
```

Check `world` and any slot-specific `package.use` entries. The old `:0.0`
and `:0.0-neomacs` slots now refer to releases only.

## Terminal and graphical use

`gui` follows the Gentoo profile. For a terminal-only install, use these
`package.use` entries. Omit the second line for standalone use.

```text
app-editors/neomacs::neomacs-gentoo -gui
app-editors/emacs::neomacs-gentoo -gui
```

`-gui` makes the launcher use `-nw` and skips the desktop files, graphical
runtime dependencies and video. `terminal` controls the embedded terminal,
not `-nw`. Upstream still builds the renderer and links Fontconfig, FreeType
and GLib. Other packages such as `dbus[X]` can still pull in X11.

With `gui`, select at least one of `X` or `wayland` and one of `opengl`
(EGL) or `vulkan` on `app-editors/neomacs`. Provide a compatible driver.
For example, `gui wayland -X vulkan -opengl -video` requests Wayland and
Vulkan without inline video. Match `gui`, `video`, `terminal` and `jit` on
the compatibility package. Video defaults on with `gui`. GStreamer and other
packages can have their own graphics dependencies.

## Supported platforms

The Linux targets match the [upstream Docker matrix](https://github.com/eval-exec/neomacs/blob/main/.github/workflows/docker-release.yml).
Both release packages use testing keywords. Live builds require explicit opt-in.

| CPU | Docker | Gentoo keyword |
| --- | --- | --- |
| x86_64 | `linux/amd64` | `~amd64` |
| aarch64 | `linux/arm64` | `~arm64` |

## What gets installed

- `app-editors/neomacs` installs the launcher, client, desktop assets and
  private files under `/usr/libexec/neomacs/<slot>/` and
  `/usr/share/neomacs/<slot>/`. TLS and tree-sitter are built in.
- `app-editors/emacs` adds links to that slot and to Gentoo's `site-start.el`.
  Neomacs registers system packages before `init.el`. `--no-site-file`
  skips registration but keeps the package directories. `-Q` also skips
  those directories. Only the compatibility package advertises `ssl` and
  `tree-sitter` to packages with Emacs USE dependencies.

## Known gaps

- `imagemagick` image loading is unimplemented upstream → consumers needing
  `app-editors/emacs[imagemagick]` will not resolve.
- Neomacs does not provide `etags`, `ctags` or `ebrowse`.

## Layout

- `app-editors/neomacs/` — byte-identical live and release ebuilds. `PV` selects
  the Git checkout or the upstream release tag.
- `scripts/generate-release.sh` — refreshes Git dependencies and licenses from
  the release lockfile before copying the recipe. Only maintainers need it.
- `app-editors/emacs/` — version and USE dependencies for both channels.
- `eclass/neomacs-compat.eclass` — shared symlink and eselect hooks.
- `DESIGN.md` — why it's built this way (dependency model, eselect/site-lisp
  mechanics, experiments, publish flow). Read it before changing the ebuild.
- `AGENTS.md` — maintainer runbook for AI agents.
