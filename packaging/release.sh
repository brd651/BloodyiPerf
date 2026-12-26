#!/usr/bin/env bash
# Build a self-contained Linux distribution from the two release binaries.
set -euo pipefail
umask 022
here=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
source "$here/packaging/common.sh"
cd "$here"
[[ $(uname -s) == Linux ]] || fail 'Release packaging requires Linux'
[[ $(./bloodyiperf --version) == "BloodyiPerf $version" ]] || fail 'Tester version mismatch'
[[ $(./bench/monitor --version) == "BloodyiPerf Monitor $version" ]] || fail 'Monitor version mismatch'
[[ $(awk -F '"' '/^[[:space:]]*version:/ {print $2}' bench/package.blood) == "$version" ]] ||
    fail 'Monitor package version mismatch'
for name in "${programs[@]}"; do
    grep -Fq "BloodyiPerf $version" "man/$name.1" || fail "Check the version of man/$name.1"
done

bundle=bloodyiperf-$version
platform=linux-$(uname -m)
archive=$bundle-$platform.tar.gz
mkdir -p dist
tmp=$(mktemp -d "$here/dist/.build.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
dir=$tmp/$bundle
mkdir -p "$dir"/{man,packaging}
install -m 755 bloodyiperf "$dir/$bundle"
install -m 755 bench/monitor "$dir/bloodyiperf-monitor-$version"
install -m 755 install.sh uninstall.sh "$dir/"
install -m 644 packaging/common.sh packaging/OPENSSL-LICENSE.txt "$dir/packaging/"
install -m 644 man/{bloodyiperf,bloodyiperf-monitor}.1 "$dir/man/"
install -m 644 INSTALL.md "$dir/"
printf '%s\n' "$version" > "$dir/VERSION"
(cd "$dir" && sha256sum -- VERSION "$bundle" "bloodyiperf-monitor-$version" \
    install.sh uninstall.sh packaging/common.sh packaging/OPENSSL-LICENSE.txt man/*.1 INSTALL.md > SHA256SUMS)
# Give archive entries the release date unless the builder supplies an epoch.
release_date=$(awk -F '"' 'NR == 1 {print $2}' man/bloodyiperf.1)
epoch=${SOURCE_DATE_EPOCH:-$(date -u -d "$release_date" +%s)}
tar --sort=name --mtime="@$epoch" --owner=0 --group=0 --numeric-owner \
    -czf "$tmp/$archive" -C "$tmp" "$bundle"
for name in "${programs[@]}"; do
    mv -T -- "$dir/$name-$version" "$tmp/$name-$version-$platform"
done
(cd "$tmp" && sha256sum -- "$archive" > "$archive.sha256" &&
    sha256sum -- "$bundle-$platform" "bloodyiperf-monitor-$version-$platform" > "$bundle-$platform.sha256")
for file in "$archive" "$archive.sha256" "$bundle-$platform" "bloodyiperf-monitor-$version-$platform" "$bundle-$platform.sha256"; do
    mv -fT -- "$tmp/$file" "dist/$file"
done
printf 'Created dist/%s and versioned executables for %s\n' "$archive" "$platform"
