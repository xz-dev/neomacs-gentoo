# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit neomacs-compat

DESCRIPTION="Emacs dependency and eselect integration for live Neomacs"
HOMEPAGE="https://github.com/eval-exec/neomacs"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0.0-neomacs"
PROPERTIES="live"

# The Emacs version bounds elisp dependencies. Only the runtime tracks HEAD.
RDEPEND="~app-editors/neomacs-9999:0.0[gui=,jit=,ssl,terminal=,tree-sitter,video=]"
