#!/usr/bin/env bash
set -euo pipefail
umask 022
here=$(cd -- "$(dirname -- "$0")" && pwd -P)
action=install
source "$here/packaging/common.sh"
parse_options "$@"

if [[ -f $here/VERSION ]]; then
    (cd "$here" && sha256sum --check --strict --quiet SHA256SUMS) || fail 'Release checksum check failed'
    tester=$here/bloodyiperf-$version
    sampler=$here/bloodyiperf-monitor-$version
else
    tester=$here/bloodyiperf
    sampler=$here/bench/monitor
fi
[[ -x $tester && -x $sampler ]] || fail 'Run make build monitor before installing from source'
[[ $("$tester" --version) == "BloodyiPerf $version" ]] || fail 'Tester version mismatch. Rebuild both programs.'
[[ $("$sampler" --version) == "BloodyiPerf Monitor $version" ]] || fail 'Monitor version mismatch. Rebuild both programs.'
# In payload order, except for VERSION which is generated on installation.
sources=("$tester" "$sampler" "$here/man/bloodyiperf.1" "$here/man/bloodyiperf-monitor.1"
         "$here/uninstall.sh" "$here/packaging/common.sh")
if ! legacy_package "$version"; then
    sources+=("$here/packaging/OPENSSL-LICENSE.txt")
fi
for file in "${sources[@]}"; do [[ -f $file && -r $file ]] || fail "Missing $file"; done

if ! "$dry_run"; then mkdir -p -- "$base"; fi
lock_releases
links check "$version" "-$version"
links check current ""
if exists "$release"; then
    check_release "$version"
    for i in "${!sources[@]}"; do
        cmp -s "${sources[i]}" "$release/${payload[i]}" ||
            fail "A different build of $version is installed. Uninstall it explicitly first."
    done
fi
printf 'Install BloodyiPerf %s under %s and make it active\n' "$version" "${root:-/}"
if "$dry_run"; then exit 0; fi

mkdir -p -- "$root/bin" "$root/share/man/man1"
if ! exists "$release"; then
    # Publish a complete version directory before activating its public names.
    tmp=$(mktemp -d -- "$base/.install.XXXXXXXX")
    trap 'rm -rf -- "$tmp"' EXIT
    install -m 755 -- "$tester" "$tmp/bloodyiperf"
    install -m 755 -- "$sampler" "$tmp/bloodyiperf-monitor"
    # man-db expects the resolved path of a section 1 page to contain man1.
    install -D -m 644 -t "$tmp/man1" -- "$here"/man/{bloodyiperf,bloodyiperf-monitor}.1
    install -m 755 -- "$here/uninstall.sh" "$tmp/"
    install -Dm 644 -- "$here/packaging/common.sh" "$tmp/packaging/common.sh"
    if ! legacy_package "$version"; then
        install -m 644 -- "$here/packaging/OPENSSL-LICENSE.txt" "$tmp/packaging/"
    fi
    printf '%s\n' "$version" > "$tmp/VERSION"
    (cd "$tmp" && sha256sum -- "${payload[@]}" > SHA256SUMS)
    chmod 755 "$tmp"
    mv -T -- "$tmp" "$release"
    trap - EXIT
fi
links create "$version" "-$version"
links create current ""
ln -sfnT -- "$version" "$current"
printf 'Installed %s/bin/bloodyiperf and %s/bin/bloodyiperf-monitor\n' "$root" "$root"
printf 'To remove this version, run %s/uninstall.sh\n' "$release"
