#!/usr/bin/env bash
# Exercise the extracted release, source installer and installed uninstaller.
set -Eeuo pipefail
here=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
source "$here/packaging/common.sh"
unset PREFIX DESTDIR MANPATH
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
trap 'printf "Installation test failed on line %d\n" "$LINENO" >&2' ERR
export HOME="$tmp/test home"
mkdir "$HOME"
prefix=$HOME/.local
base=$prefix/lib/bloodyiperf
bundle=bloodyiperf-$version
build=$bundle-linux-$(uname -m)
archive=$build.tar.gz

reject() {
    if "$@" > "$tmp/unexpected.log" 2>&1; then
        fail "Expected rejection of $*"
    fi
}

(cd "$here/dist" && sha256sum -c "$archive.sha256" "$build.sha256")
cd "$HOME"
tar -xzf "$here/dist/$archive"
cd "$bundle"
sha256sum --quiet -c SHA256SUMS
for name in "${programs[@]}"; do
    cmp "$name-$version" "$here/dist/$name-$version-linux-$(uname -m)"
    groff -ww -man -Tutf8 "man/$name.1" > /dev/null 2> "$tmp/warnings"
    if [[ -s $tmp/warnings ]]; then cat "$tmp/warnings" >&2; exit 1; fi
done

./install.sh --user --dry-run
reject ./install.sh --prefix relative
reject ./install.sh --user --prefix "$prefix"
reject ./install.sh --prefix "$prefix/../outside"
reject ./uninstall.sh --user --version ../../outside
[[ ! -e $prefix ]]
./install.sh --user
./install.sh --user
cmp packaging/OPENSSL-LICENSE.txt "$base/$version/packaging/OPENSSL-LICENSE.txt"
manroot=$prefix/share/man
mandb -u -q -c "$manroot" 2> "$tmp/warnings"
if [[ -s $tmp/warnings ]]; then cat "$tmp/warnings" >&2; exit 1; fi
for suffix in "" "-$version"; do
    [[ $("$prefix/bin/bloodyiperf$suffix" --version) == "BloodyiPerf $version" ]]
    [[ $("$prefix/bin/bloodyiperf-monitor$suffix" --version) == "BloodyiPerf Monitor $version" ]]
    for name in "${programs[@]}"; do
        "$prefix/bin/$name$suffix" --help > "$tmp/help"
        grep -Fq "$name" "$tmp/help"
        whatis -M "$manroot" "$name$suffix" > /dev/null
        MANPAGER=cat MANWIDTH=100 man -M "$manroot" 1 "$name$suffix" > "$tmp/man"
        grep -Fq "BloodyiPerf $version" "$tmp/man"
    done
done
# Open a write-only descriptor and remove the sole reader before launching
# either program. A race with head(1) could let a small write succeed.
mkfifo "$tmp/closed"
exec 9<>"$tmp/closed"
exec 8>"$tmp/closed"
exec 9>&-
for name in "${programs[@]}"; do
    status=0
    "$prefix/bin/$name" --help >&8 2>"$tmp/diagnostic" || status=$?
    [[ $status == 1 ]]
    grep -Fq 'Broken pipe' "$tmp/diagnostic"
done
exec 8>&-

./uninstall.sh --user --dry-run
[[ -x $prefix/bin/bloodyiperf ]]

# Refuse to remove changed files, even after a public link is replaced.
printf 'keep\n' > "$prefix/report.json"
printf '\n' >> "$base/$version/man1/bloodyiperf.1"
reject ./uninstall.sh --user
[[ -x $prefix/bin/bloodyiperf && -s $base/$version/man1/bloodyiperf.1 ]]
cp man/bloodyiperf.1 "$base/$version/man1/bloodyiperf.1"
link=$prefix/share/man/man1/bloodyiperf-monitor.1
ln -sfnT "$prefix/report.json" "$link"
reject ./uninstall.sh --user
[[ -x $prefix/bin/bloodyiperf && $(readlink "$link") == "$prefix/report.json" ]]
unlink "$link"
./install.sh --user
[[ -r $link ]]

# Simulate two distinct releases with version-only stubs. Never run old builds.
stub=$tmp/stub
mkdir -p "$stub/bench" "$stub/packaging"
cp install.sh uninstall.sh "$stub/"
cp packaging/common.sh "$stub/packaging/"
cp -r man "$stub/"
for v in 0.0.10 0.0.2; do
    printf 'version: "%s"\n' "$v" > "$stub/package.blood"
    printf '#!/bin/sh\necho BloodyiPerf %s\n' "$v" > "$stub/bloodyiperf"
    printf '#!/bin/sh\necho BloodyiPerf Monitor %s\n' "$v" > "$stub/bench/monitor"
    chmod +x "$stub/bloodyiperf" "$stub/bench/monitor"
    "$stub/install.sh" --user
done
[[ $("$prefix/bin/bloodyiperf" --version) == "BloodyiPerf 0.0.2" ]]
[[ $("$prefix/bin/bloodyiperf-$version" --version) == "BloodyiPerf $version" ]]
./install.sh --user
[[ $(readlink "$base/current") == "$version" ]]
./uninstall.sh --user
[[ $("$prefix/bin/bloodyiperf" --version) == "BloodyiPerf 0.0.10" ]]
[[ $("$prefix/bin/bloodyiperf-monitor" --version) == "BloodyiPerf Monitor 0.0.10" ]]
./uninstall.sh --user --version 0.0.2
[[ $(readlink "$base/current") == 0.0.10 ]]
./uninstall.sh --user --version 0.0.10
./uninstall.sh --user
[[ $(<"$prefix/report.json") == keep && ! -e $base ]]
[[ -z $(find "$prefix/bin" "$prefix/share/man/man1" -mindepth 1 -print -quit) ]]

# A collision on the last public name must leave the others unpublished.
printf 'keep\n' > "$link"
reject ./install.sh --user
[[ $(<"$link") == keep && ! -L $prefix/bin/bloodyiperf && ! -e $base/$version ]]

stage=$tmp/stage
mkdir -p "$stage" "$tmp/outside"
ln -s "$tmp/outside" "$stage/escape"
reject ./install.sh --destdir "$stage" --prefix /escape/app
[[ ! -e $tmp/outside/app ]]
DESTDIR="$stage" PREFIX="/opt/test space" "$here/install.sh"
mv "$stage/opt/test space" "$tmp/moved"
[[ $("$tmp/moved/bin/bloodyiperf" --version) == "BloodyiPerf $version" ]]
[[ -r $tmp/moved/share/man/man1/bloodyiperf.1 ]]
"$tmp/moved/lib/bloodyiperf/$version/uninstall.sh"
[[ ! -L $tmp/moved/bin/bloodyiperf && ! -e $tmp/moved/lib/bloodyiperf ]]

printf '\n' >> man/bloodyiperf.1
reject ./install.sh --prefix "$tmp/tampered"
[[ ! -e $tmp/tampered ]]
printf 'BloodyiPerf %s installation tests passed.\n' "$version"
