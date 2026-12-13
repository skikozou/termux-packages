#!/usr/bin/env bash
# Usage: changed-packages.sh PACKAGES_FILE NAME...
# Prints the package directory name of each NAME (subpackages map to their
# parent) whose version differs from PACKAGES_FILE or is missing there.
set -euo pipefail
cd "$(dirname "$(realpath "$0")")/../.."

packages_file=$1
shift

. scripts/build/termux_extract_dep_info.sh
export TERMUX_ARCH=aarch64 TERMUX_INSTALL_DEPS=true

repo_version() {
	awk -v pkg="$1" '$1 == "Package:" { p = ($2 == pkg) } p && $1 == "Version:" { print $2; exit }' "$packages_file"
}

declare -A printed=()
for name in "$@"; do
	if [[ -f "packages/$name/build.sh" ]]; then
		dir="packages/$name"
	else
		subpkg=$(compgen -G "packages/*/$name.subpackage.sh" | head -n 1) || {
			echo "No package or subpackage named '$name'" >&2
			exit 1
		}
		dir=${subpkg%/*}
	fi
	version=$(set +eu; termux_extract_dep_info "$name" "$dir" | tail -n 1 | cut -d ' ' -f 2)
	if [[ "$(repo_version "$name")" != "$version" && -z "${printed[$dir]:-}" ]]; then
		printed[$dir]=1
		echo "${dir##*/}"
	fi
done
