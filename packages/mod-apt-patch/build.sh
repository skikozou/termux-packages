TERMUX_PKG_HOMEPAGE=https://github.com/skikozou/termux-packages
TERMUX_PKG_DESCRIPTION="Install official Termux packages into com.termux.mod by rewriting their paths before dpkg unpacks them"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@skikozou"
TERMUX_PKG_VERSION=1.0
TERMUX_PKG_SKIP_SRC_EXTRACT=true
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_DEPENDS="apt, bash, coreutils, dpkg, findutils, grep, sed"
TERMUX_PKG_CONFFILES="
etc/apt/apt.conf.d/50mod-patch
etc/apt/preferences.d/mod-repo
etc/apt/sources.list.d/termux-upstream.list
"

# Upstream builds of these name the com.termux app itself (mod-patch-deb refuses them), drop the
# com.termux.mod key (termux-keyring) or must match the version of apt (apt-transport-tor).
MOD_PINNED_PACKAGES="apt apt-transport-tor termux-am termux-am-socket termux-core termux-exec termux-keyring termux-tools"

termux_step_make_install() {
	install -Dm755 "$TERMUX_PKG_BUILDER_DIR/mod-patch-deb" "$TERMUX_PREFIX/bin/mod-patch-deb"
	install -Dm755 "$TERMUX_PKG_BUILDER_DIR/mod-apt-patch-hook" "$TERMUX_PREFIX/libexec/mod-apt-patch-hook"

	mkdir -p "$TERMUX_PREFIX"/etc/apt/{apt.conf.d,preferences.d,sources.list.d}
	echo "DPkg::Pre-Install-Pkgs:: \"$TERMUX_PREFIX/libexec/mod-apt-patch-hook\";" \
		> "$TERMUX_PREFIX/etc/apt/apt.conf.d/50mod-patch"
	echo "deb https://packages-cf.termux.dev/apt/termux-main stable main" \
		> "$TERMUX_PREFIX/etc/apt/sources.list.d/termux-upstream.list"
	local host=${TERMUX_REPO_URL[0]#https://}
	{
		echo "Package: $MOD_PINNED_PACKAGES"
		echo "Pin: origin \"${host%%/*}\""
		echo "Pin-Priority: 990"
	} > "$TERMUX_PREFIX/etc/apt/preferences.d/mod-repo"
}

termux_step_create_debscripts() {
	echo "#!$TERMUX_PREFIX/bin/sh" > postinst
	echo "ln -sfn files ${TERMUX_PREFIX%/files/usr}/f" >> postinst
}
