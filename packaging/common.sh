# Shared by the Linux installer, uninstaller and release builder.
# Callers set "here" to the source tree, extracted archive or installed version.
fail() { printf 'BloodyiPerf: %s\n' "$*" >&2; exit 1; }
valid_version() { [[ $1 =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; }
exists() { [[ -e $1 || -L $1 ]]; }

if [[ -f $here/VERSION ]]; then
    version=$(<"$here/VERSION")
else
    version=$(awk -F '"' '/^[[:space:]]*version:/ {print $2}' "$here/package.blood")
fi
valid_version "$version" || fail "Invalid package version"
programs=(bloodyiperf bloodyiperf-monitor)
base_payload=(bloodyiperf bloodyiperf-monitor man1/bloodyiperf.1 man1/bloodyiperf-monitor.1
              uninstall.sh packaging/common.sh)

# Releases through 1.8.x predate the bundled crypto library.
legacy_package() { [[ $1 =~ ^(0\.|1\.[0-8]\.) ]]; }

release_files() {
    local -n list=$2
    list=("${base_payload[@]}")
    if ! legacy_package "$1"; then list+=(packaging/OPENSSL-LICENSE.txt); fi
    list+=(VERSION)
}

usage() {
    printf 'Usage: %s [--user | --prefix DIR] [--destdir DIR] [--dry-run]' "${0##*/}"
    if [[ $action == uninstall ]]; then printf ' [--version X.Y.Z]'; fi
    printf '\n\n%s BloodyiPerf %s and its monitor and manuals.\n' "${action^}" "$version"
    cat <<'EOF'
  --user         Use $HOME/.local
  --prefix DIR   Absolute installation prefix (PREFIX, default /usr/local)
  --destdir DIR  Stage beneath an absolute directory (DESTDIR)
  --dry-run      Check the plan without writing to the installation
  -h, --help     Show this help
EOF
    if [[ $action == uninstall ]]; then
        printf '  --version X.Y.Z  Remove a specific installed version\n'
    fi
}

parse_options() {
    local use_home=false use_prefix=false dir
    prefix=${PREFIX-/usr/local}
    destdir=${DESTDIR-}
    dry_run=false
    if [[ $action == uninstall && $here == */lib/bloodyiperf/"$version" ]]; then
        prefix=${here%/lib/bloodyiperf/*}
        prefix=${prefix:-/}
        destdir=
    fi
    while (( $# )); do
        case $1 in
            --user) use_home=true; prefix="${HOME:?HOME is unset}/.local" ;;
            --prefix|--destdir|--version)
                (( $# >= 2 )) || fail "Missing value for $1"
                case $1 in
                    --prefix) use_prefix=true; prefix=$2 ;;
                    --destdir) destdir=$2 ;;
                    --version) [[ $action == uninstall ]] || fail 'Use --version with uninstall.sh'
                               version=$2 ;;
                esac
                shift ;;
            --prefix=*) use_prefix=true; prefix=${1#*=} ;;
            --destdir=*) destdir=${1#*=} ;;
            --dry-run) dry_run=true ;;
            -h|--help) usage; exit 0 ;;
            *) fail "Unknown option $1 (try --help)" ;;
        esac
        shift
    done
    [[ $use_home != true || $use_prefix != true ]] || fail 'Choose either --user or --prefix'
    valid_version "$version" || fail "Invalid version $version"
    [[ $prefix == /* && ( -z $destdir || $destdir == /* ) ]] || fail 'Use absolute paths for PREFIX and DESTDIR'
    [[ $prefix/ != */../* && $destdir/ != */../* ]] || fail 'Parent traversal is not allowed'
    release_files "$version" payload
    root=${destdir%/}${prefix%/}
    base=$root/lib/bloodyiperf
    release=$base/$version
    current=$base/current
    # Relative links must remain inside the staged tree and work after relocation.
    for dir in "$root/bin" "$root/lib" "$base" "$root/share" "$root/share/man" "$root/share/man/man1"; do
        if exists "$dir"; then
            [[ -d $dir && ! -L $dir ]] || fail "Expected a directory at $dir"
        fi
    done
    if [[ -n $destdir ]]; then
        local stage
        stage=$(realpath -m -- "$destdir")
        [[ $(realpath -m -- "$root/")/ == "${stage%/}/"* ]] || fail 'Prefix escapes DESTDIR'
    fi
}

# A checksum file is data, never a list of paths to remove. Only the fixed
# payload below may be read or removed by the package manager.
check_release() {
    local dir=$base/$1 file
    [[ -d $dir && ! -L $dir && ! -L $dir/packaging && ! -L $dir/man1 ]] || fail "Unrecognized release $dir"
    local -a files
    release_files "$1" files
    for file in "${files[@]}" SHA256SUMS; do
        [[ -f $dir/$file && ! -L $dir/$file ]] || fail "Missing or replaced $dir/$file"
    done
    [[ $(<"$dir/VERSION") == "$1" ]] || fail "Unexpected version in $dir"
    [[ -x $dir/bloodyiperf && -x $dir/bloodyiperf-monitor && -x $dir/uninstall.sh ]] ||
        fail "Missing execute permission in $dir"
    (cd "$dir" && sha256sum -- "${files[@]}" | cmp -s - SHA256SUMS) ||
        fail "Modified files in $dir. Preserving the installation."
}

lock_releases() {
    active=
    if [[ -d $base ]]; then
        exec 9<"$base"
        flock -x 9
    fi
    if exists "$current"; then
        [[ -L $current ]] || fail "Unmanaged path $current"
        active=$(readlink -- "$current")
        valid_version "$active" || fail "Unmanaged link $current"
        check_release "$active"
    fi
}

# Check every public name before changing any of them.
links() {
    local mode=$1 target=$2 suffix=$3 name
    for name in "${programs[@]}"; do
        manage_link "$mode" "$root/bin/$name$suffix" "../lib/bloodyiperf/$target/$name"
        manage_link "$mode" "$root/share/man/man1/$name$suffix.1" "../../../lib/bloodyiperf/$target/man1/$name.1"
    done
}

manage_link() {
    local mode=$1 path=$2 target=$3
    if exists "$path"; then
        [[ -L $path && $(readlink -- "$path") == "$target" ]] || fail "Unmanaged path $path"
        if [[ $mode == remove ]]; then unlink -- "$path"; fi
    elif [[ $mode == create ]]; then
        ln -sT -- "$target" "$path"
    fi
}
