# neomacs-gentoo

Gentoo overlay for [Neomacs](https://github.com/eval-exec/neomacs), a
GPU-powered Emacs fork written in Rust. Install `app-editors/neomacs` to run
`neomacs` directly. Install `app-editors/emacs:31-neomacs` instead to also
satisfy Emacs dependencies and register Neomacs with `eselect emacs`.

Experimental: Neomacs is alpha software, not a drop-in GNU Emacs substitute.
Keep GNU Emacs installed for rollback.

## Use

```sh
# add the overlay
eselect repository add neomacs-gentoo git https://github.com/xz-dev/neomacs-gentoo.git
emaint sync -r neomacs-gentoo
```

On stable amd64, add the first line to `package.accept_keywords`. Add the
second line too if you want the Emacs compatibility package.

```text
app-editors/neomacs::neomacs-gentoo ~amd64
app-editors/emacs:31-neomacs::neomacs-gentoo ~amd64
```

Choose one install command:

```sh
# Standalone: does not change /usr/bin/emacs
emerge -av app-editors/neomacs::neomacs-gentoo

# Or: install Neomacs with Emacs compatibility, alongside GNU emacs:31
emerge -av app-editors/emacs:31-neomacs::neomacs-gentoo
```

The compatibility package preserves an existing selection. To switch:

```sh
eselect emacs list
eselect emacs set emacs-31-neomacs
```

To revert, run `eselect emacs set emacs-31` if GNU Emacs 31 is installed.

**Upgrading from the single package:** use the compatibility command above.
Portage upgrades the same slot to `-r1` and pulls in the matching Neomacs
snapshot. If you set `jit`, `terminal` or `video` in `package.use`, set the
same values on both packages.

## What gets installed

- `app-editors/neomacs` installs `/usr/bin/neomacs`, the desktop entry and
  icon, `/usr/libexec/neomacs/{neomacs,neomacs.pdump}` and
  `/usr/share/neomacs/{etc,lisp}`. The launcher sets `NEOMACS_RUNTIME_ROOT`
  and loads Gentoo site-lisp when present.
- `app-editors/emacs:31-neomacs` adds only `/usr/bin/emacs-31-neomacs`, a
  relative symlink to `neomacs`. It depends on `emacs-common` for site-lisp
  and `eselect-emacs` for `/usr/bin/emacs`.

## Known gaps

- `imagemagick` image loading is unimplemented upstream → consumers needing
  `app-editors/emacs[imagemagick]` will not resolve.
- `emacsclient` / `etags` / `ctags` / `ebrowse` are not provided; selecting
  neomacs drops the generic `/usr/bin/emacsclient` symlink until you re-select
  a GNU slot.

## Layout

- `app-editors/neomacs/` — pinned source, offline Cargo inputs, build and install.
- `app-editors/emacs/` — version and USE dependencies, symlink and eselect hooks.
- `DESIGN.md` — why it's built this way (dependency model, eselect/site-lisp
  mechanics, experiments, publish flow). Read it before changing the ebuild.
- `AGENTS.md` — maintainer runbook for AI agents.
