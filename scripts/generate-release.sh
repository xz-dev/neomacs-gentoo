#!/bin/bash
# Generate the release ebuild without changing the standalone live template.
set -euo pipefail

[[ $# == 1 && $1 =~ ^[0-9]+\.[0-9]+\.[0-9]+(-r[1-9][0-9]*)?$ ]] || {
	echo "Usage: $0 <version>[-rN] (e.g. 0.0.23-r1)" >&2
	exit 2
}
version=${1%-r*}
pkg=app-editors/neomacs
template=$pkg/neomacs-9999.ebuild
grep -Fxq "SLOT=\"${version%.*}\"" "$template" || {
	echo "Update the Neomacs series slots and migrations before packaging $version" >&2
	exit 1
}
upstream=https://github.com/eval-exec/neomacs
tag=refs/tags/v${version}
commit=$(git ls-remote --exit-code --tags --sort=refname "${upstream}.git" \
	"${tag}" "${tag}^{}" | tail -1 | cut -f1)
[[ $commit =~ ^[0-9a-f]{40}$ ]]

distdir=${DISTDIR:-$(portageq envvar DISTDIR)}
work=$(mktemp -d /var/tmp/neomacs-release.XXXXXXXX)
trap 'rm -rf -- "$work"' EXIT
archive="${distdir}/neomacs-${version}.gh.tar.gz"
if [[ ! -f $archive ]]; then
	curl -fL --retry 2 "${upstream}/archive/${commit}.tar.gz" -o "$work/source.tar.gz"
	mv -n "$work/source.tar.gz" "$archive"
fi
# An existing distfile for a different commit must not supply the lockfile.
src=neomacs-${commit}
tar -xzf "$archive" -C "$work" "$src/"{Cargo.toml,Cargo.lock,crates/neomacs/Cargo.toml}

out=neomacs-$1.ebuild
cp "$template" "$work/$out"
sed -i -e "s/^NEOMACS_COMMIT=\"\"$/NEOMACS_COMMIT=\"$commit\"/" \
	-e 's/^KEYWORDS=""$/KEYWORDS="~amd64 ~arm64"/' "$work/$out"
pycargoebuild -C -M -d "$distdir" -i "$work/$out" "$work/$src/crates/neomacs"
bash -n "$work/$out"
mv "$work/$out" "$pkg/$out"
