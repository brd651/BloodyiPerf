#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd -P)
action=uninstall
source "$here/packaging/common.sh"
parse_options "$@"
lock_releases
if ! exists "$release"; then
    printf 'BloodyiPerf %s is not installed under %s\n' "$version" "${root:-/}"
    exit 0
fi

check_release "$version"
links check "$version" "-$version"
fallback=
if [[ $active == "$version" ]]; then
    links check current ""
    # Keep the remaining versions usable when removing the active release.
    for dir in "$base"/*; do
        other=${dir##*/}
        if valid_version "$other" && [[ $other != "$version" && -f $dir/SHA256SUMS ]]; then
            fallback=$(printf '%s\n' "$fallback" "$other" | sort -V | tail -n 1)
        fi
    done
    if [[ -n $fallback ]]; then check_release "$fallback"; fi
fi
printf 'Remove BloodyiPerf %s from %s\n' "$version" "${root:-/}"
if [[ -n $fallback ]]; then printf 'Restore BloodyiPerf %s\n' "$fallback"; fi
if "$dry_run"; then exit 0; fi

if [[ $active == "$version" ]]; then
    if [[ -n $fallback ]]; then
        ln -sfnT -- "$fallback" "$current"
    else
        links remove current ""
        unlink -- "$current"
    fi
fi
links remove "$version" "-$version"
for file in "${payload[@]}" SHA256SUMS; do unlink -- "$release/$file"; done
# Never recursively remove install directories, user data or other releases.
rmdir --ignore-fail-on-non-empty -- "$release/man1" "$release/packaging" "$release" "$base"
