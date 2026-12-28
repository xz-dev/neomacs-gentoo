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
# The per-slot launchers and runtime directories require -r2.
RDEPEND="
	~app-editors/neomacs-0.0.23:0.0[gui=,jit=,terminal=,video=]
	>=app-editors/neomacs-0.0.23-r2:0.0
"
