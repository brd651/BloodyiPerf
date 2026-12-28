# Installing BloodyiPerf 2.2.0

For Windows x64, follow the [portable EXE and ZIP guide](WINDOWS.md).
The ZIP includes the native tester and resource monitor. The guide covers
checksum verification, PowerShell examples, uninstallation and building both
programs with `make windows-package`. The steps below cover Linux.

The Linux package includes the tester, the resource sampler and both
section 1 man pages. The static Linux x86-64 tester includes OpenSSL
libcrypto. The archive and installation include its Apache 2.0 license
in `packaging/OPENSSL-LICENSE.txt`. Installation starts no services and changes no
network settings. It leaves your shell configuration alone.

## Install from the release archive

Use a trusted release for your CPU architecture. The following example
uses the Linux x86-64 build. Put the archive and its `.sha256` file in
the same directory. Run these commands there.

```sh
sha256sum -c bloodyiperf-2.2.0-linux-x86_64.tar.gz.sha256
tar -xzf bloodyiperf-2.2.0-linux-x86_64.tar.gz
cd bloodyiperf-2.2.0
./install.sh --user
export PATH="$HOME/.local/bin:$PATH"
bloodyiperf --version
bloodyiperf-monitor --version
bloodyiperf --local -t 1
```

The installer uses Bash, GNU coreutils, `cmp` and `flock` on Linux.
The archive needs no Blood compiler. It includes `SHA256SUMS` for the
extracted files. Checksums detect changes to the files. Obtain the
archive and its published digest from a source you trust.

For a system-wide installation under `/usr/local`, run
`sudo ./install.sh` in the extracted directory. Use `--dry-run` to
inspect either plan first. Use the same installation scope for removal.

## Use the binaries without installing

The two standalone downloads share one checksum file. Place all three
in a directory and verify them before setting execute permissions.

```sh
sha256sum -c bloodyiperf-2.2.0-linux-x86_64.sha256
chmod +x bloodyiperf-2.2.0-linux-x86_64 bloodyiperf-monitor-2.2.0-linux-x86_64
./bloodyiperf-2.2.0-linux-x86_64 --version
./bloodyiperf-monitor-2.2.0-linux-x86_64 --help
```

Use the archive for installer scripts and manuals.

## Use the manuals

```sh
man 1 bloodyiperf
man 1 bloodyiperf-monitor
man 1 bloodyiperf-2.2.0
```

If your manual viewer skips the user prefix, run
`man -M "$HOME/.local/share/man" 1 bloodyiperf` or add the directory
to `MANPATH`. To read either page before installing, use
`man -l man/bloodyiperf.1` or `man -l man/bloodyiperf-monitor.1`.

## Install from the source tree

Install Blood 0.0.25, Clang 16 or newer and OpenSSL 3 development files
(`libssl-dev` on Ubuntu). Native builds use the host's `libcrypto.so.3`.
The root `workspace.blood` pins the compiler version for both programs.
Keep `vendor/` with the source tree. It supplies the unmodified
Blood-runtime 1.6.0 packages. Run `make verify-runtime` to check their
file list and SHA-256 digests. No separate runtime install is needed.
When upgrading an
existing checkout, check `.tools/bin/blood --version` if present. The
Makefile prefers that executable over the one on your PATH.
Run the following commands as your ordinary user in the project root.

```sh
make build monitor
./install.sh --user
```

Alternatively, `make install PREFIX="$HOME/.local"` builds and installs
both commands. For a system install, build first, then run
`sudo ./install.sh`. Run `make release` to produce the two standalone,
architecture-qualified executables, archive and checksums in `dist/`.
The source tree retains `./bloodyiperf` and `./bench/monitor` for
existing benchmark scripts. The installed sampler is `bloodyiperf-monitor`.

### Static Linux build

The 2.2.0 x86-64 build uses musl and OpenSSL 3.5.10. Use a verified
[OpenSSL source archive](https://openssl-library.org/source/) and a
fresh extraction. This example assumes the tarball is in the project
root on Ubuntu with GCC, Perl, Make, Linux headers and the Blood tools.
The SHA-256 below applies only to that release. For later releases,
verify the matching upstream digest before building.

```sh
set -e
printf '%s  %s\n' 809c73022dfbda5dc7c6c6908cb838d59cbbace61c02f4e6b5cbf0b3c456ca03 openssl-3.5.10.tar.gz | sha256sum -c -
mkdir -p .tools
(cd .tools && apt-get download musl-dev)
dpkg-deb -x .tools/musl-dev_*_amd64.deb .tools/musl
tar -xzf openssl-3.5.10.tar.gz -C .tools
make -j4 musl-crypto OPENSSL_SRC=.tools/openssl-3.5.10
make optimized monitor
file bloodyiperf bench/monitor
```

`make musl-crypto` builds the library from the supplied sources in a
temporary directory. It installs only `libcrypto.a` into `.tools/musl`.
To supply your own musl sysroot, set `BLOOD_MUSL_SYSROOT` and provide
both `libc.a` and a musl build of `libcrypto.a` in its
`usr/lib/x86_64-linux-musl` directory. For a dynamically linked release,
install the matching OpenSSL 3 runtime on every target host.

Run `make test` with the native dependencies and the `openssl` command
available. For live loopback checks use
`make test-interop IPERF3=/absolute/path/to/iperf3` with an
authentication-enabled iperf3 build. The released tester runs without
the `openssl` and `iperf3` programs.

## Custom prefixes and staging

`--prefix DIR` selects the installation prefix and `--destdir DIR` adds
a temporary root. Both accept absolute paths. The corresponding environment
variables are `PREFIX` and `DESTDIR`. Command line arguments take precedence.
`--user` sets the prefix to `$HOME/.local`. Use a prefix you control.

```sh
./install.sh --prefix /opt/bloodyiperf --destdir "$PWD/stage"
./stage/opt/bloodyiperf/bin/bloodyiperf --version
./uninstall.sh --prefix /opt/bloodyiperf --destdir "$PWD/stage"
```

The equivalent Make targets accept `PREFIX` and `DESTDIR`. The package
uses relative links so a staged tree can move to its final location.
Within the prefix, the installer expects real directories for `bin`,
`lib`, `lib/bloodyiperf`, `share`, `share/man` and `share/man/man1`.

## Upgrades and removal

Installing a version makes it active for both commands and their manuals.
The active commands are `bloodyiperf` and `bloodyiperf-monitor`.
Use `bloodyiperf-2.2.0` and `bloodyiperf-monitor-2.2.0` to pin a release.
Reinstalling an identical release selects it again. To replace a different
build with the same version number, remove the installed build first.

The files live in `PREFIX/lib/bloodyiperf/2.2.0/`.
Links in `PREFIX/bin` and `PREFIX/share/man/man1` select the active
release via `PREFIX/lib/bloodyiperf/current` or point to a specific
version. Installation stops if a public name belongs to something else.

```sh
./uninstall.sh --user --dry-run
./uninstall.sh --user --version 2.2.0
```

Without `--version`, the uninstaller removes the version it shipped with.
If the original archive is gone, the installed copy knows its own prefix.

```sh
"$HOME/.local/lib/bloodyiperf/2.2.0/uninstall.sh"
```

For a system install use `sudo /usr/local/lib/bloodyiperf/2.2.0/uninstall.sh`.
From source, `make uninstall PREFIX="$HOME/.local"` removes this release
without rebuilding. Removing the active version selects the highest
remaining installed version. The last uninstall removes the managed links.
The scripts check installed file checksums and link targets before removal.
They stop if managed files have changed. Preserve any edits and restore
the original files before retrying. Reports, logs and unrelated files
remain in place.
