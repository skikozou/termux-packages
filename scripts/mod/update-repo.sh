#!/usr/bin/env bash
# Usage: update-repo.sh REPO_DIR DEB...
# Adds DEBs to REPO_DIR/pool/main, replacing other versions of the same package,
# then regenerates the indexes and signs Release with the default key of $GNUPGHOME.
set -euo pipefail

repo=$(realpath "$1")
shift
pool="$repo/pool/main"
dist="dists/stable"
mkdir -p "$pool" "$repo/$dist/main/binary-aarch64"

declare -A current=()
for deb in "$pool"/*.deb; do
	[[ -e "$deb" ]] || continue
	current[$(dpkg-deb -f "$deb" Package)]=$deb
done

for deb in "$@"; do
	read -r name version arch < <(dpkg-deb -W --showformat='${Package} ${Version} ${Architecture}\n' "$deb")
	if [[ -n "${current[$name]:-}" ]]; then
		rm -f "${current[$name]}"
	fi
	# no epoch in file names: colons break artifact uploads
	current[$name]="$pool/${name}_${version#*:}_${arch}.deb"
	cp "$deb" "${current[$name]}"
done

cd "$repo"
apt-ftparchive packages pool > "$dist/main/binary-aarch64/Packages"
xz -kf "$dist/main/binary-aarch64/Packages"
rm -f "$dist/Release" "$dist/Release.gpg" "$dist/InRelease"
apt-ftparchive \
	-o APT::FTPArchive::Release::Origin=termux-mod \
	-o APT::FTPArchive::Release::Label=termux-mod \
	-o APT::FTPArchive::Release::Suite=stable \
	-o APT::FTPArchive::Release::Codename=stable \
	-o APT::FTPArchive::Release::Architectures=aarch64 \
	-o APT::FTPArchive::Release::Components=main \
	release "$dist" > Release.tmp
mv Release.tmp "$dist/Release"
gpg --batch --yes --armor --detach-sign -o "$dist/Release.gpg" "$dist/Release"
gpg --batch --yes --clearsign -o "$dist/InRelease" "$dist/Release"
