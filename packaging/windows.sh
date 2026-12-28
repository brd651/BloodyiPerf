#!/usr/bin/env bash
# Cross-link Blood's native Win64 console program with the MinGW-w64 CRT.
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
cd "$here"
source packaging/common.sh
if [[ -d $here/.tools/win-cross/usr/bin ]]; then
    export PATH="$here/.tools/win-cross/usr/bin:$PATH"
fi
export BLOOD_CC=${BLOOD_CC:-clang-21}
export BLOOD_CPU=${BLOOD_CPU:-x86-64}
jobs=${WINDOWS_JOBS:-3}
[[ $jobs =~ ^[1-9][0-9]*$ ]] || fail 'Set WINDOWS_JOBS to a positive integer'
name="bloodyiperf-$version-windows-x86_64"
monitor="bloodyiperf-monitor-$version-windows-x86_64"
crypto="$here/.tools/win-crypto/libcrypto.a"
build=$(mktemp -d)
trap 'rm -rf -- "${build:?}"' EXIT
case "${1:-build}" in
    crypto)
        [[ -f ${OPENSSL_SRC:-}/Configure ]] || fail 'Supply OPENSSL_SRC (see WINDOWS.md)'
        src=$(realpath -- "$OPENSSL_SRC")
        mkdir -p "$(dirname "$crypto")"
        cd "$build"
        perl "$src/Configure" mingw64 --cross-compile-prefix=x86_64-w64-mingw32- \
            no-asm no-shared no-async no-tests no-dso no-module no-engine no-apps \
            no-docs no-filenames no-autoload-config -Os -ffunction-sections -fdata-sections
        make -j"$jobs" build_generated
        make -j"$jobs" libcrypto.a
        install -m 644 libcrypto.a "$crypto"
        exit ;;
    package)
        cp "dist/$name.exe" "$build/bloodyiperf.exe"
        cp "dist/$monitor.exe" "$build/bloodyiperf-monitor.exe"
        cp WINDOWS.md packaging/OPENSSL-LICENSE.txt "$build/"
        (cd "$build" && python3 -m zipfile -c "$name.zip" bloodyiperf.exe bloodyiperf-monitor.exe WINDOWS.md OPENSSL-LICENSE.txt)
        install -m 644 "$build/$name.zip" dist/
        (cd dist && sha256sum "$name.zip" > "$name.zip.sha256")
        exit ;;
    build|monitor) ;;
    *) fail 'Expected build, crypto or package' ;;
esac

if [[ ${1:-build} == monitor ]]; then
    name=$monitor
    project="$here/bench"
    extra=()
else
    project="$here"
    extra=("$crypto")
    [[ -s $crypto ]] || fail 'Build the Windows OpenSSL library first (see WINDOWS.md)'
fi
lib=$(dirname "$(x86_64-w64-mingw32-gcc -print-file-name=crt2.o)")
gccdir=$(dirname "$(x86_64-w64-mingw32-gcc -print-file-name=libgcc.a)")
[[ -f $lib/crt2.o && -f $gccdir/libgcc.a ]] || fail 'Install the x86-64 MinGW-w64 development tools'
(cd "$project" && "${BLOOD:-blood}" build --target x86_64-pc-windows-msvc --emit ir -o "$build/ir")
# Blood 0.0.25 emits Windows IR and a version resource. Compile the same
# Win64 ABI with GNU runtime conventions, then honor Blood's COFF directives
# with lld-link. Keep every object and the resource in a fresh build directory.
printf '%s\0' "$build"/ir/*.ll | xargs -0 -n1 -P"$jobs" bash -c '
    exec "$BLOOD_CC" --target=x86_64-w64-windows-gnu -Wno-override-module -Os \
        -ffunction-sections -fdata-sections -c "$1" -o "${1%.ll}.o"
' _
"${LLD_LINK:-lld-link-21}" /machine:x64 /subsystem:console /entry:mainCRTStartup /stack:8388608 \
    /opt:ref /opt:icf /Brepro /manifest:no "/out:$build/$name.exe" \
    "$lib/crt2.o" "$gccdir/crtbegin.o" "$build"/ir/*.o "$build"/ir/*.res "${extra[@]}" \
    "$lib"/lib{mingw32,mingwex,msvcrt,ws2_32,synchronization,bcrypt,crypt32,advapi32,user32,iphlpapi,pdh,kernel32}.a \
    "$gccdir"/lib{gcc,gcc_eh}.a "$gccdir/crtend.o"
mkdir -p dist
install -m 755 "$build/$name.exe" dist/
(cd dist && sha256sum "$name.exe" > "$name.exe.sha256")
