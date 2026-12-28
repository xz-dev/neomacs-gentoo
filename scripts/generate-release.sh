#!/bin/bash
# Refresh the release inputs in the shared recipe, then copy it verbatim.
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
archive="${distdir}/neomacs-${version}-tag.gh.tar.gz"
if [[ ! -f $archive ]]; then
	curl -fL --retry 2 "${upstream}/archive/${tag}.tar.gz" -o "$work/source.tar.gz"
	mv -n "$work/source.tar.gz" "$archive"
fi
# An existing distfile for a different commit must not supply the lockfile.
[[ $(git get-tar-commit-id < <(gzip -dc "$archive")) == "$commit" ]] || {
	echo "Archive does not match $tag ($commit)" >&2
	exit 1
}
src=neomacs-${version}
tar -xzf "$archive" -C "$work" "$src/"{Cargo.toml,Cargo.lock,crates/neomacs/Cargo.toml}

out=neomacs-$1.ebuild
# pycargoebuild only recognizes a top-level GIT_CRATES assignment.
sed '/^\tdeclare -A GIT_CRATES=(/,/^\t)$/s/^\t//' "$template" > "$work/$out"
pycargoebuild -u -M -d "$distdir" -i "$work/$out" "$work/$src/crates/neomacs"
sed -i -e '/^CRATES="$/{N;s/\n"$/"/;}' \
	-e '/^declare -A GIT_CRATES=(/,/^)$/s/^/\t/' "$work/$out"
bash -n "$work/$out"
cp "$work/$out" "$template"
cp "$template" "$pkg/$out"
