# AGENTS.md — neomacs-gentoo maintainer runbook

Maintainer-facing commands and invariants for this overlay. **Read `DESIGN.md`
first** — it is the single source of truth for *why* the ebuild is shaped this
way (dependency model, eselect/site-lisp mechanics, experiment evidence). This
file is only the *how*.

## Package ownership and versioning

- `app-editors/neomacs` owns the build, pdump, runtime, desktop files,
  `/usr/bin/neomacs` and `/usr/bin/neomacsclient`. Neither command requires
  Emacs or `emacs-common`.
- `app-editors/emacs` pins one matching runtime. Keep `emacs-common`,
  `eselect-emacs` and the shared hooks in `eclass/neomacs-compat.eclass`.
  Install only the relative symlinks `emacs-${SLOT} -> neomacs` and
  `emacsclient-emacs-${SLOT} -> neomacsclient` in `/usr/bin`. Only eselect
  may create the unversioned `emacs` and `emacsclient` links.

Use the **Neomacs release** for the runtime PV and the **measured Emacs
version** for the compatibility PV. The two numbers change independently.

| Channel | Runtime PV | Compatibility PV | Runtime dependency example |
| --- | --- | --- | --- |
| Release | Tag without `v` | `emacs-version` | `~app-editors/neomacs-0.0.23:0.0` |
| Live | `9999` | `<emacs-version>.9999` | `~app-editors/neomacs-9999:0.0` |

`31.1` is a measurement, not a permanent prefix. Test the built image for
**each** channel. Never copy the runtime PV to the compatibility package:
`emacs-0.0.23` fails `emacs-common`'s `>=app-editors/emacs-26.1:*`, while
`emacs-9999` falsely satisfies `>=app-editors/emacs-32:*`. Neither SLOT nor
eselect changes version comparisons.

## Don't regress

- Keep `cargo xtask fresh-build --skip-build` in `src_compile` — it patches the
  pdump fingerprint into the binary then dumps the matching image. Replacing it
  with plain `cargo build` reproduces the `pdump fingerprint mismatch` startup
  crash (exit 101).
- In release ebuilds, redirect Git entries in `[patch.crates-io]` to their
  unpacked `GIT_CRATES` paths, including `winit` since v0.0.23. The live
  ebuild uses `cargo_live_src_unpack` instead.
- Edit the runtime recipe only in `app-editors/neomacs/neomacs-9999.ebuild`.
  Both channels must build with Gentoo main-tree eclasses alone. Neither
  may require local `files/`, an overlay eclass or the release generator.
- Keep `insopts -m0644 -p` before installing Lisp. Copy order must not make
  sources appear newer than the bytecode.
- Wrapper `set --` is prepend-only. argv must end as `-L<subdirs> -l
  site-gentoo <user-args>`: `-l` after every `-L`, before caller args.
- Require `ssl tree-sitter` on both packages. Match `gui`, `jit`, `terminal`
  and `video` with `=` USE dependencies on the runtime. Never declare
  `imagemagick` while upstream lacks support.
- Let the profile set `gui`. Gate GStreamer, the Cargo feature, the xtask
  linkage check and the plugin notice on **both** `gui` and `video`.
  `-gui` selects `-nw`. It does not remove upstream's Rust renderer.

## Bump a release

1. `.github/workflows/check-release.yml` checks the official tag, source digest,
   byte equality and compatibility dependency daily or on demand. It does not publish.
   Never append a date to either PV.
2. From the overlay root, run the following with a writable `DISTDIR`:

   ```sh
   scripts/generate-release.sh 0.0.23-r1
   pkgdev manifest app-editors/neomacs
   ```

   Use the version without `v`. For a packaging fix, pass the new `-rN`
   suffix too. It changes the output filename, not the tag or distfile.
   The script verifies the tag archive against the peeled commit, refreshes
   Git dependencies and licenses in `9999` with `pycargoebuild -u -M -i`,
   then copies it verbatim. Both overlays use the
   same `neomacs-${PV}-crates.tar.xz` from `gentoo-zh/gentoo-deps`. Verify the
   asset before running `pkgdev manifest`. If missing, run `generator.yml`
   with `LANG=rust`, `REPO=eval-exec/neomacs`, `TAG=v${PV}`, `P=neomacs-${PV}`
   and `WORKDIR=crates/neomacs`. Never overwrite a published archive.
   Keep `CRATES=""` and the crate license marker in the template. Review the
   generated Git paths, licenses, toolchain floor and native dependencies.
   For recipe-only edits with unchanged inputs, copy `9999` over the current
   release and verify with `cmp`. Never hand-edit the release copy.
3. Build and install the runtime in isolation. Run the new launcher, not the
   host's `emacs`: `neomacs --no-site-file -batch -q --eval '(princ emacs-version)'`.
4. Update the compatibility `RDEPEND` to the new runtime PV and slot. `~`
   permits runtime revisions. If the measured Emacs version stays the same,
   bump the compatibility revision when the pin changes. For example, moving
   from Neomacs `0.0.23-r1` to `0.0.24` with Emacs `31.1` changes
   `emacs-31.1-r1` to `emacs-31.1-r2`. For a new Emacs version, start
   without `-rN`. Drop the `0.0.23-r1` minimum when repinning to a newer
   release that ships `neomacsclient`.
5. Match both release ebuilds to upstream's Linux Docker platforms:
   `~amd64 ~arm64`. Leave both live ebuilds unkeyworded. Use exact `**`
   opt-ins only. Update the channel examples in `DESIGN.md`.

## Change the Neomacs series

- Use Neomacs `major.minor` for the runtime slot and `<series>-neomacs`
  for the compatibility slot. Write the series literally in the live template
  for `eix` without a metadata cache. The generator checks the release series.
  Both channels share the same slots and eselect target, e.g. `:0.0`,
  `:0.0-neomacs` and `emacs-0.0-neomacs`.
- For a series change such as `0.0` to `0.1`, update both channels' slots,
  runtime pins and eselect migration hook together. Add both `slotmove`
  entries under `profiles/updates/`. Shared runtime paths rule out parallel
  installs. `gentoo-zh` must supply its own runtime `slotmove` for its users.

## Sync to gentoo-zh

- Copy the tested release and `9999` runtime ebuilds **verbatim** from here.
  Verify both with `cmp`. Fix differences here and regenerate, never patch
  the downstream copies. Do not copy `app-editors/emacs` or its eclass.
- Run `pkgdev manifest` downstream. Preserve downstream maintainers and
  document local USE flags such as `tree-sitter` in its `metadata.xml`.
  Check the downstream `slotmove` separately.
- Track `eval-exec/neomacs` releases in `.github/workflows/overlay.toml`
  with `use_latest_release = true`, `prefix = "v"` and
  `deps = { lang = "rust", workdir = "crates/neomacs" }`. Keep autobump off:
  a rename alone cannot refresh Git dependencies or licenses.

## Verify before committing

- **Check the checkout first**: `/var/db/repos/neomacs-gentoo` is a separate
  git clone. For local changes, point `PORTAGE_REPOSITORIES` at the working
  tree and verify `portageq get_repo_path / neomacs-gentoo` before testing.
  For published changes, run `emerge --sync neomacs-gentoo` first.
- Run `pkgcheck scan --repo "$PWD"`. Check dependency resolution on amd64
  and arm64. Report profile checks separately from native builds.
- Run `emerge -pvt` with only Gentoo and this overlay. Test standalone
  installs without an installed compatibility package. Test release and live
  keywords separately. Mask `app-editors/emacs::gentoo` in the test root
  and include `app-emacs/ebuild-mode`. Each pair must satisfy the versioned
  Emacs dependencies without a second editor. Repeat without the mask:
  Portage may prefer a higher GNU revision in another slot.
- In isolated Gentoo roots, install with just `-gui` and again with
  `-gui -video -terminal`. Check TTY, batch and daemon/client without display
  libraries. Check that no desktop files or GStreamer links remain.
- With `gui`, test X11, Wayland and both against EGL, Vulkan and both,
  with and without `video`. Verify the installed dependencies, desktop files,
  launcher and ELF linkage. Report rendering separately from installation.
- Upgrade and switch channels through the compatibility atom when installed.
  Test release → live → release. For slot changes, start from a copy of the
  old installation. Verify both installed slots and the `world` entry.
  Check the automatic selection **before** calling `eselect emacs set`:
  migrate a selected Neomacs target and preserve a valid GNU selection.
- `ebuild <neomacs-ebuild> clean unpack` → check the snapshot, crates and
  git checkouts in `work/`.
- `ebuild <neomacs-ebuild> compile` → cargo build + xtask byte-compile finish
  (slow; run detached, it's the full Emacs lisp tree).
- In the isolated root, verify that standalone Neomacs runs without site-lisp
  and that `neomacsclient --version` works. Neither generic command may
  change. Upgrade a selected Neomacs pair and verify `emacs` and `emacsclient`
  resolve to `neomacs` and `neomacsclient` before running eselect manually.
  Test a named daemon with `emacsclient -s NAME -e '(emacs-version)'`.
  Check that no installed `.el` is newer than its matching `.elc`.
- Run `eselect emacs set emacs-<series>-neomacs` inside the test root.
  Test `/usr/bin/emacs` four ways: normal startup loads `site-gentoo` and
  activates `ebuild-mode`, `--no-site-file` keeps site directories and permits
  byte-compilation, `--no-site-lisp` excludes them, and the version probe
  matches the standalone result for that channel.

## Done when

Run a real `emerge` of the new package pair with dependency resolution enabled.
Verify the installed versions, binary and pdump against the new VDB entries.
The four checks must pass on those installed files. A preview, a symlink-only
merge or a build under a previous PV does not qualify.
