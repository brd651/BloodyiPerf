# Installing BloodyiPerf 1.6.0

The Linux package includes the tester, the resource sampler and both
section 1 man pages. Installation starts no services and changes no
network settings. It leaves your shell configuration alone.

## Install from the release archive

Use a trusted release for your CPU architecture. The following example
uses the Linux x86-64 build. Put the archive and its `.sha256` file in
the same directory. Run these commands there.

```sh
sha256sum -c bloodyiperf-1.6.0-linux-x86_64.tar.gz.sha256
tar -xzf bloodyiperf-1.6.0-linux-x86_64.tar.gz
cd bloodyiperf-1.6.0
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
sha256sum -c bloodyiperf-1.6.0-linux-x86_64.sha256
chmod +x bloodyiperf-1.6.0-linux-x86_64 bloodyiperf-monitor-1.6.0-linux-x86_64
./bloodyiperf-1.6.0-linux-x86_64 --version
./bloodyiperf-monitor-1.6.0-linux-x86_64 --help
```

Use the archive for installer scripts and manuals.

## Use the manuals

```sh
man 1 bloodyiperf
man 1 bloodyiperf-monitor
man 1 bloodyiperf-1.6.0
```

If your manual viewer skips the user prefix, run
`man -M "$HOME/.local/share/man" 1 bloodyiperf` or add the directory
to `MANPATH`. To read either page before installing, use
`man -l man/bloodyiperf.1` or `man -l man/bloodyiperf-monitor.1`.

## Install from the source tree

With Blood 0.0.22 and the Linux build tools available, build as your
ordinary user in the project root.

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
Use `bloodyiperf-1.6.0` and `bloodyiperf-monitor-1.6.0` to pin a release.
Reinstalling an identical release selects it again. To replace a different
build with the same version number, remove the installed build first.

The files live in `PREFIX/lib/bloodyiperf/1.6.0/`.
Links in `PREFIX/bin` and `PREFIX/share/man/man1` select the active
release via `PREFIX/lib/bloodyiperf/current` or point to a specific
version. Installation stops if a public name belongs to something else.

```sh
./uninstall.sh --user --dry-run
./uninstall.sh --user --version 1.6.0
```

Without `--version`, the uninstaller removes the version it shipped with.
If the original archive is gone, the installed copy knows its own prefix.

```sh
"$HOME/.local/lib/bloodyiperf/1.6.0/uninstall.sh"
```

For a system install use `sudo /usr/local/lib/bloodyiperf/1.6.0/uninstall.sh`.
From source, `make uninstall PREFIX="$HOME/.local"` removes this release
without rebuilding. Removing the active version selects the highest
remaining installed version. The last uninstall removes the managed links.
The scripts check installed file checksums and link targets before removal.
They stop if managed files have changed. Preserve any edits and restore
the original files before retrying. Reports, logs and unrelated files
remain in place.
