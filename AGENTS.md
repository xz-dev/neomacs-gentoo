# AGENTS.md — neomacs-gentoo maintainer runbook

Maintainer-facing commands and invariants for this overlay. **Read `DESIGN.md`
first** — it is the single source of truth for *why* the ebuild is shaped this
way (dependency model, eselect/site-lisp mechanics, experiment evidence). This
file is only the *how*.

## The one invariant

`app-editors/neomacs:0` owns the build, runtime, desktop files and launcher.
`app-editors/emacs:31-neomacs` depends on the matching snapshot and installs
only the versioned symlink to `neomacs`. Keep `emacs-common` and
`eselect-emacs` on the compatibility package. `emacs-common` pulls in Emacs
via `PDEPEND`.

`/usr/bin/emacs` must run Neomacs when the user selects it, AND Portage must
resolve `>=app-editors/emacs-${NEED_EMACS}:*` to the compatibility package.
Test both mechanisms. Never ship `/usr/bin/emacs` — eselect owns it.

## Don't regress

- Keep `cargo xtask fresh-build --skip-build` in `src_compile` — it patches the
  pdump fingerprint into the binary then dumps the matching image. Replacing it
  with plain `cargo build` reproduces the `pdump fingerprint mismatch` startup
  crash (exit 101).
- Keep the `cosmic-text` and `freetype-sys` git-to-path rewrites in
  `src_prepare`. Let `cargo.eclass` handle `winit`.
- Wrapper `set --` is prepend-only. argv must end as `-L<subdirs> -l
  site-gentoo <user-args>`: `-l` after every `-L`, before caller args.
- Declare only real IUSE. `ssl/gui/tree-sitter` are unconditionally built →
  declared + `REQUIRED_USE`. `imagemagick` is unimplemented upstream → never
  declare it.

## Bump version (new Neomacs snapshot)

1. Set `NEOMACS_COMMIT` in `app-editors/neomacs`. Give **both** ebuilds the
   same PV, `<emacs-version>_p<YYYYMMDD>`. Use the built image's version
   (`neomacs -batch -q --eval '(princ emacs-version)'`), not a tag. Keep
   the compatibility package's USE dependencies in sync with the main package.
2. Run `pycargoebuild crates/neomacs` in the upstream checkout. Update
   `CRATES`, `GIT_CRATES` and the path rewrites in the main ebuild.
3. Run `ebuild app-editors/neomacs/neomacs-<PV>.ebuild manifest`. The
   compatibility package has no distfiles.

## Verify before committing

- **Check the checkout first**: `/var/db/repos/neomacs-gentoo` is a separate
  git clone. For local changes, point `PORTAGE_REPOSITORIES` at the working
  tree and verify `portageq get_repo_path / neomacs-gentoo` before testing.
  For published changes, run `emerge --sync neomacs-gentoo` first.
- `pkgcheck scan --repo "$PWD"` → clean.
- Run `emerge -pvt` for each package. The standalone install must not pull in
  Emacs. The compatibility install must pull in the matching Neomacs snapshot.
- `ebuild <neomacs-ebuild> clean unpack` → check the snapshot, crates and
  git checkouts in `work/`.
- `ebuild <neomacs-ebuild> compile` → cargo build + xtask byte-compile finish
  (slow; run detached, it's the full Emacs lisp tree).
- In an isolated root without site-lisp, check the standalone install:

  ```sh
  test ! -L /usr/bin/emacs-31-neomacs &&
    test "$(neomacs -batch -q --eval '(princ emacs-version)')" = 31.1
  ```

- Install the compatibility package in the same root. Check that
  `test /usr/bin/emacs-31-neomacs -ef /usr/bin/neomacs` succeeds.
  Run `emacs-31-neomacs` four ways: bare (site-gentoo loads, `ebuild-mode`
  activates), `--no-site-file` (site dirs still on load-path, byte-compile
  works), `--no-site-lisp` (clean), version probe
  (`--no-site-file -batch -q --eval '(princ emacs-version)'`).

## Done when

A new snapshot is *done* when `emerge` of the new PV succeeds end-to-end and
`eselect emacs set emacs-<slot>-neomacs` + the four wrapper checks pass on the
installed files — not when the ebuild merely parses.
