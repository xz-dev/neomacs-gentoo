# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

# @ECLASS: neomacs-compat.eclass
# @MAINTAINER:
# https://github.com/xz-dev/neomacs-gentoo/issues
# @SUPPORTED_EAPIS: 8
# @BLURB: Register a release or live Neomacs launcher with eselect emacs

case ${EAPI} in
	8) ;;
	*) die "Unsupported EAPI ${EAPI}" ;;
esac

# Consumers such as scala-ts-mode require emacs[tree-sitter]. Both features are built in.
IUSE="gui +jit +ssl +terminal +tree-sitter +video"
REQUIRED_USE="ssl tree-sitter"
RDEPEND="
	app-emacs/emacs-common[gui?]
	app-eselect/eselect-emacs
"
IDEPEND="app-eselect/eselect-emacs"

# @FUNCTION: neomacs-compat_src_install
# @DESCRIPTION:
# Register versioned targets. Only eselect owns the unversioned links.
neomacs-compat_src_install() {
	local series=${SLOT%-neomacs}
	dosym "neomacs-${series}" "/usr/bin/emacs-${SLOT}"
	dosym "neomacsclient-${series}" "/usr/bin/emacsclient-emacs-${SLOT}"
	# Neomacs loads site-start before early-init.el and skips site-lisp with -Q.
	dosym -r /etc/emacs/site-start.el "/usr/share/neomacs/${series}/site-lisp/site-start.el"
}

# @FUNCTION: neomacs-compat_pkg_preinst
# @DESCRIPTION:
# Remember the old choice before the outgoing package removes its target.
neomacs-compat_pkg_preinst() {
	local target
	target=$(readlink "${EROOT}/usr/bin/emacs") || target=
	_NEOMACS_PREVIOUS_TARGET=${target##*/}
}

# @FUNCTION: neomacs-compat_pkg_postinst
# @DESCRIPTION:
# Migrate the old Neomacs selection without overriding a GNU Emacs choice.
neomacs-compat_pkg_postinst() {
	# update ifunset skips companion links when the editor link is already valid.
	if [[ ${_NEOMACS_PREVIOUS_TARGET} == "emacs-${SLOT}" ||
		${_NEOMACS_PREVIOUS_TARGET} == emacs-31-neomacs ||
		( ${_NEOMACS_PREVIOUS_TARGET} == emacs-0.0-neomacs &&
			${SLOT} == 0.0-vcs-neomacs && ! -e ${EROOT}/usr/bin/emacs-0.0-neomacs ) ]]; then
		eselect --root="${ROOT}" emacs set "emacs-${SLOT}"
	else
		eselect --root="${ROOT}" emacs update ifunset
	fi
	elog "To select Neomacs:      eselect emacs set emacs-${SLOT}"
	elog "To revert to GNU Emacs: eselect emacs set emacs-31"
	elog "Neomacs lacks imagemagick support and does not provide etags, ctags or ebrowse."
}

# @FUNCTION: neomacs-compat_pkg_postrm
# @DESCRIPTION:
# Replace a dangling selection when the compatibility package is removed.
neomacs-compat_pkg_postrm() {
	eselect --root="${ROOT}" emacs update ifunset
}

EXPORT_FUNCTIONS src_install pkg_preinst pkg_postinst pkg_postrm
