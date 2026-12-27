# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.96.0"

# Release copies fill these from the upstream tag and Cargo.lock before inherit.
NEOMACS_COMMIT=""
CRATES=""

inherit cargo desktop toolchain-funcs xdg

DESCRIPTION="GPU-powered Emacs fork rewriting Emacs internals in Rust"
HOMEPAGE="https://github.com/eval-exec/neomacs"
if [[ ${PV} == 9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/eval-exec/neomacs.git"
else
	[[ -n ${NEOMACS_COMMIT} && -n ${CRATES} ]] || die "Missing release commit or crates"
	SRC_URI="
		https://github.com/eval-exec/neomacs/archive/${NEOMACS_COMMIT}.tar.gz -> ${P}.gh.tar.gz
		${CARGO_CRATE_URIS}
	"
	S="${WORKDIR}/${PN}-${NEOMACS_COMMIT}"
fi

LICENSE="GPL-3+ FDL-1.3+ CC-BY-SA-3.0 CC-BY-SA-4.0 CC-BY-4.0 HPND PCRE PSF-2 unicode W3C"
# Dependent crate licenses
LICENSE+="
	Apache-2.0 Apache-2.0-with-LLVM-exceptions BSD-2 BSD Boost-1.0 CDDL
	CDLA-Permissive-2.0 IJG ISC LGPL-3 MIT MPL-2.0 UoI-NCSA Unicode-3.0
	Unicode-DFS-2016 ZLIB
"

if [[ ${PV} == 9999 ]]; then
	SLOT="0.0"
else
	SLOT="$(ver_cut 1-2)"
fi
KEYWORDS=""
IUSE="+jit +ssl +gui +terminal +tree-sitter +video"
REQUIRED_USE="gui ssl tree-sitter"

RESTRICT="test"

DEPEND="
	>=dev-db/sqlite-3.45.3:3
	dev-libs/wayland
	media-libs/fontconfig
	media-libs/freetype
	media-libs/mesa
	media-libs/vulkan-loader[X,wayland]
	sys-apps/dbus
	sys-libs/ncurses:=
	virtual/zlib:=
	x11-libs/libX11
	x11-libs/libXcursor
	x11-libs/libXfixes
	x11-libs/libXi
	x11-libs/libXrandr
	x11-libs/libXrender
	x11-libs/libxcb
	x11-libs/libxkbcommon[X]
	video? (
		dev-libs/glib:2
		>=media-libs/gstreamer-1.20:1.0
		>=media-libs/gst-plugins-base-1.20:1.0
	)
"
RDEPEND="${DEPEND}"
BDEPEND="
	sys-apps/texinfo
	virtual/pkgconfig
"

QA_FLAGS_IGNORED="usr/libexec/${PN}/${PN}"
DOCS=( README.md )

src_unpack() {
	if [[ ${PV} == 9999 ]]; then
		git-r3_src_unpack
		cd "${S}" || die
		cargo_live_src_unpack
	else
		cargo_src_unpack
	fi
}

src_prepare() {
	default

	# Use the system SQLite rather than the copy bundled by rusqlite.
	sed -i '/^rusqlite = /s/"bundled"//' Cargo.toml || die

	# cargo.eclass redirects Git sources, but not direct [patch.crates-io] entries.
	if [[ ${PV} != 9999 ]]; then
		local crate uri commit dir
		for crate in "${!GIT_CRATES[@]}"; do
			grep -q "^${crate} = { git = " Cargo.toml || continue
			IFS=';' read -r uri commit dir _ <<< "${GIT_CRATES[${crate}]}"
			dir="${WORKDIR}/${dir//%commit%/${commit}}"
			[[ -f ${dir}/Cargo.toml ]] || die "Missing checkout for ${crate}"
			sed -i "s|^${crate} = { git = .*|${crate} = { path = \"${dir}\" }|" Cargo.toml || die
			grep -Fqx "${crate} = { path = \"${dir}\" }" Cargo.toml || die "Missing patch for ${crate}"
		done
	fi

	# xtask checks for linked GStreamer even with --skip-build. Check the
	# opposite contract for USE=-video without skipping the pdump stage.
	if ! use video; then
		sed -i -e 's/if !has_gstreamer {/if has_gstreamer {/' \
			-e 's/LinkedGstreamer/NoGstreamer/' crates/xtask/src/fresh_build/mod.rs || die
	fi
}

src_configure() {
	local myfeatures=(
		sqlite
		$(usev jit)
		$(usev terminal neo-term)
		$(usev video)
	)
	cargo_src_configure --no-default-features
}

src_compile() {
	# The final binary needs the full ncursesw linker set for termcap symbols.
	local ncurses_libs ncurses_link
	ncurses_libs=$("$(tc-getPKG_CONFIG)" --libs ncursesw) || die "failed to query ncursesw libs"
	for ncurses_link in ${ncurses_libs}; do
		RUSTFLAGS+=" -C link-arg=${ncurses_link}"
	done

	cargo_src_compile -p "${PN}"

	# Patch the executable fingerprint before producing the matching pdump.
	cargo_env cargo xtask \
		fresh-build \
		--release \
		--skip-build \
		--bin-dir "$(cargo_target_dir)" \
		--runtime-root "${S}" || die
}

src_install() {
	local target_dir=$(cargo_target_dir)
	local libexec_dir="/usr/libexec/${PN}"
	local runtime_dir="/usr/share/${PN}"

	exeinto "${libexec_dir}"
	doexe "${target_dir}/neomacs"

	insinto "${libexec_dir}"
	doins "${target_dir}/neomacs.pdump"

	# Load Gentoo site-lisp only when installed. Prepend -l before -L so the
	# aggregate sees every directory and runs before the caller's arguments.
	cat > "${T}/${PN}" <<-EOF || die
		#!/bin/sh
		export NEOMACS_RUNTIME_ROOT="\${NEOMACS_RUNTIME_ROOT:-${EPREFIX}${runtime_dir}}"
		_site_lisp="${EPREFIX}/usr/share/emacs/site-lisp"
		_no_site_lisp=0 _no_site_file=0
		for _a in "\$@"; do
			case "\$_a" in
				-Q|--quick) _no_site_file=1 ;;
				--no-site-lisp) _no_site_lisp=1 ;;
				--no-site-file|-nl) _no_site_file=1 ;;
			esac
		done
		if [ \$_no_site_lisp -eq 0 ] && [ -d "\$_site_lisp" ]; then
			if [ \$_no_site_file -eq 0 ] && [ -f "\$_site_lisp/site-gentoo.el" ]; then
				set -- -l site-gentoo "\$@"
			fi
			for _d in "\$_site_lisp"/*/; do
				[ -d "\$_d" ] && set -- -L "\${_d%/}" "\$@"
			done
			set -- -L "\$_site_lisp" "\$@"
		fi
		exec "${EPREFIX}${libexec_dir}/neomacs" "\$@"
	EOF
	dobin "${T}/${PN}"

	insinto "${runtime_dir}"
	doins -r etc info lisp

	domenu crates/neomacs-display-runtime/assets/neomacs.desktop
	newicon -s scalable crates/neomacs-display-runtime/assets/window-icon.svg "${PN}.svg"

	einstalldocs
	dodoc -r docs
}

pkg_postinst() {
	xdg_pkg_postinst
	elog "Neomacs is experimental and not a drop-in GNU Emacs substitute."
	if use video; then
		elog "Install GStreamer plugin packages as needed for media formats."
	fi
}
