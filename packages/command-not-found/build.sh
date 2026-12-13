TERMUX_PKG_HOMEPAGE=https://github.com/termux/command-not-found
TERMUX_PKG_DESCRIPTION="Suggest installation of packages in interactive shell sessions"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="Yaksh Bariya <thunder-coding@termux.dev>"
TERMUX_PKG_GENERATE_REPOLOGY_METADATA=false
TERMUX_PKG_VERSION=3.5.0
TERMUX_PKG_REVISION=24
TERMUX_PKG_SRCURL="https://github.com/termux/command-not-found/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=1c3681c9c5046a2f9ecaa250361e78cdc30ba2baabc0dfa11accfb6982721b13
TERMUX_PKG_DEPENDS="libc++"

termux_step_pre_configure() {
	export TERMUX_PREFIX
	export TERMUX_SCRIPTDIR
	termux_setup_nodejs

	# Suggest the official Termux packages (installed through mod-apt-patch) instead of
	# the mod repository from repo.json: the header names must stay termux-{main,root,x11}
	# and the paths are rewritten to the mod prefix so generate-db.js matches its bin/ prefix.
	local dir="$TERMUX_PKG_TMPDIR/cnf-repos" path name dist
	local json='{"pkg_format": "debian"'
	for path in packages:termux-main:stable root-packages:termux-root:root x11-packages:termux-x11:x11; do
		IFS=: read -r path name dist <<< "$path"
		mkdir -p "$dir/$name/dists/$dist"
		curl -fsSL --retry 3 "https://packages-cf.termux.dev/apt/$name/dists/$dist/Contents-$TERMUX_ARCH.gz" \
			| gzip -dc \
			| sed "s|^data/data/com\.termux/files/usr/|${TERMUX_PREFIX#/}/|" \
			| gzip > "$dir/$name/dists/$dist/Contents-$TERMUX_ARCH.gz"
		json+=", \"$path\": {\"name\": \"$name\", \"distribution\": \"$dist\", \"url\": \"file://$dir/$name\"}"
	done
	echo "$json}" > "$dir/repo.json"
	sed -i "s|join(TERMUX_SCRIPTDIR, \"repo.json\")|\"$dir/repo.json\"|" "$TERMUX_PKG_SRCDIR/generate-db.js"
	grep -q "\"$dir/repo.json\"" "$TERMUX_PKG_SRCDIR/generate-db.js"
}
