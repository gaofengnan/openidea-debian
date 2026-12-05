![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/gaofengnan/openidea-debian/total)
![GitHub Downloads (all assets, latest release)](https://img.shields.io/github/downloads/gaofengnan/openidea-debian/latest/total)
![GitHub Release](https://img.shields.io/github/v/release/gaofengnan/openidea-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/gaofengnan/openidea-debian)

<h1>
   <p align="center">
     <a href="https://openidea.sh"><img src="https://github.com/gaofengnan/openidea-debian/blob/main/openidea-logo.png" alt="OpenIDEA Logo" width="128" style="margin-right: 20px"></a>
     <a href="https://www.debian.org/"><img src="https://github.com/gaofengnan/openidea-debian/blob/main/debian-logo.png" alt="Debian Logo" width="104" style="margin-left: 20px"></a>
     <br>OpenIDEA for Debian
   </p>
</h1>
<p align="center">
 The IDE you know, rebuilt in Rust.
</p>

# OpenIDEA for Debian

> Fork of [dariogriffo/openidea-debian](https://github.com/dariogriffo/openidea-debian) (MIT); the original packaging is by Dario Griffo. Served at [deb.gaofn.xyz](https://deb.gaofn.xyz) for Debian 12 (bookworm) and 13 (trixie).

This repository contains build scripts to produce the _unofficial_ Debian and
Ubuntu packages (.deb) for [OpenIDEA](https://github.com/l0ng-ai/openidea)
hosted at [deb.gaofn.xyz](https://deb.gaofn.xyz)

OpenIDEA is an open source IDE with an IntelliJ IDEA-style keymap, tool
windows and search everywhere, in a fast native (Tauri) app: editor, code
insight, debugger, Git, terminal, and database and HTTP clients for more than
60 languages. It is an independent project, not affiliated with, endorsed by
or sponsored by JetBrains s.r.o.; IntelliJ and IntelliJ IDEA are trademarks of
JetBrains s.r.o.

**The package is `open-idea` and the command is `openidea`.** The package keeps
the name upstream's own .deb uses, so if you installed upstream's .deb before,
installing from deb.gaofn.xyz upgrades it in place. Launch it from the
application menu, or run `openidea`.

Currently supported distros are:
- Debian Bookworm (v12), Trixie (v13), Forky (v14), Sid
- Ubuntu Jammy (22.04), Noble (24.04), Questing (25.10), Resolute (26.04), Stonking (26.10)

Supported architectures:
- amd64 (x86_64) - All distributions
- arm64 (aarch64) - All distributions

Upstream only publishes Linux .debs for these two architectures (glibc 2.34
on both), so there are no i386, armhf or riscv64 packages.

One package per architecture is built and shared by every suite
(`open-idea_<version>-<build>~griffo_<arch>.deb`). It repackages upstream's own
.deb: the `openidea` binary, its GStreamer asset plugin in `/usr/lib/OpenIDEA`,
the desktop entry and the icons. The dependencies are declared so they resolve
on every supported suite (WebKitGTK 4.1, GTK 3 and the t64 library renames).
The only change to upstream's files is adding `IDE` to the launcher's menu
categories.

**Every download is verified first.** Upstream signs each release asset with
its updater key (minisign, key id `1B9E41AE9F876B6D`, from upstream's
`src-tauri/tauri.conf.json`). Both the binary build and the source package
check upstream's `.deb` against that pinned key and refuse to package
anything that doesn't verify.

### Updates

Updates come through apt (`sudo apt update && sudo apt upgrade`). OpenIDEA
also has a built-in "Check for Updates…": it downloads upstream's own .deb of
the newer version and installs it with `pkexec`. Because that package has the
same name and files, nothing breaks: apt simply returns to this repository's
build when the mirror carries that version (`0.1.58-1~griffo` sorts above
upstream's `0.1.58`). The updater can't be switched off without rebuilding
OpenIDEA from source, since its update URL is compiled in.

This is an unofficial community project to provide a package that's easy to
install on Debian. If you're looking for the OpenIDEA source code, see
[OpenIDEA](https://github.com/l0ng-ai/openidea).

## Install/Update

### The Debian way

```sh
sudo install -d -m 0755 /etc/apt/keyrings
sudo curl -fsSL https://deb.gaofn.xyz/deb.gaofn.xyz.gpg -o /etc/apt/keyrings/deb.gaofn.xyz.gpg
sudo curl -fsSL https://deb.gaofn.xyz/deb.gaofn.xyz.sources -o /etc/apt/sources.list.d/deb.gaofn.xyz.sources
# Debian 12 (bookworm): fetch deb.gaofn.xyz-bookworm.sources instead
sudo apt update
sudo apt install -y open-idea
```

### Manual Installation

1. Download the .deb package for your architecture from
   the [Releases](https://github.com/gaofengnan/openidea-debian/releases) page.
2. Install it with apt, so the dependencies are pulled in.

```sh
sudo apt install ./<filename>.deb
```
## Updating

To update to a new version, just follow any of the installation methods above. There's no need to uninstall the old version; it will be updated correctly.

## Building

The build needs `minisign` (to verify upstream's signature) and Docker.

### Build for single architecture
```sh
./build.sh <openidea_version> <build_version> <architecture>
# Example: ./build.sh 0.1.57 1 arm64
```

### Build for all architectures
```sh
./build.sh <openidea_version> <build_version> all
# Example: ./build.sh 0.1.57 1 all
```

## Roadmap

- [x] Produce a .deb package on GitHub Releases
- [x] Set up a debian mirror for easier updates
- [x] Multi-architecture support (amd64, arm64)

## Disclaimer

- This repo is not open for issues related to OpenIDEA. This repo is only for _unofficial_ Debian packaging.
