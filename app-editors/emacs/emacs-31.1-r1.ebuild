# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit neomacs-compat

DESCRIPTION="Emacs dependency and eselect integration for Neomacs"
HOMEPAGE="https://github.com/eval-exec/neomacs"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0.0-neomacs"
KEYWORDS="~amd64 ~arm64"

# PV is the Emacs version reported by this Neomacs release.
# The first revision providing neomacsclient is -r1.
RDEPEND="
	~app-editors/neomacs-0.0.23:0.0[gui=,jit=,ssl,terminal=,tree-sitter,video=]
	>=app-editors/neomacs-0.0.23-r1:0.0
"
