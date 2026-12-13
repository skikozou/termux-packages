#!/usr/bin/env bash
# Usage: fetch-repo.sh URL DIR
# Copies the debs and the Packages index of the apt repository at URL into DIR.
# Exits with 2 when nothing is published at URL yet.
set -euo pipefail

url=$1
dir=$2
packages="$dir/dists/stable/main/binary-aarch64/Packages"
mkdir -p "${packages%/*}"

code=$(curl -sS -L -o "$packages" -w '%{http_code}' "$url/dists/stable/main/binary-aarch64/Packages")
if [[ "$code" == 404 ]]; then
	rm -f "$packages"
	exit 2
elif [[ "$code" != 200 ]]; then
	echo "Fetching Packages from $url failed with HTTP $code" >&2
	exit 1
fi

awk '$1 == "Filename:" { print $2 }' "$packages" |
	xargs -r -P 8 -I '{}' curl -sSfL --retry 3 --create-dirs -o "$dir/{}" "$url/{}"
awk '$1 == "Filename:" { f = $2 } $1 == "SHA256:" { print $2 "  " f }' "$packages" |
	(cd "$dir" && sha256sum --quiet -c -)
