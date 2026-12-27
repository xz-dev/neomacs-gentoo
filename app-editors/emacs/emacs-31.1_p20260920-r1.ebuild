# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Emacs dependency and eselect integration for Neomacs"
HOMEPAGE="https://github.com/eval-exec/neomacs"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="31-neomacs"
KEYWORDS="~amd64"
IUSE="+jit +ssl +gui +terminal +tree-sitter +video"
REQUIRED_USE="gui ssl tree-sitter"

# Match the snapshot and its features, but allow independent revision bumps.
RDEPEND="
	~app-editors/neomacs-${PV}[gui,jit=,ssl,terminal=,tree-sitter,video=]
	app-emacs/emacs-common
	app-eselect/eselect-emacs
"
IDEPEND="app-eselect/eselect-emacs"

src_install() {
	# eselect discovers emacs-[0-9]* and owns /usr/bin/emacs itself.
	dosym neomacs "/usr/bin/emacs-${SLOT}"
}

pkg_postinst() {
	eselect --root="${ROOT}" emacs update ifunset
	elog "To select Neomacs:      eselect emacs set emacs-${SLOT}"
	elog "To revert to GNU Emacs: eselect emacs set emacs-31"
	elog "Neomacs lacks imagemagick support and does not provide"
	elog "emacsclient, etags, ctags or ebrowse."
}

pkg_postrm() {
	eselect --root="${ROOT}" emacs update ifunset
}
