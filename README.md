# Relira Images Builder

Distro image builder for [Relira](https://relira.pages.dev): root file systems for arm64
and amd64. A folder is a family of distros: `config.json` lists its images, and one
`Dockerfile` builds them all.

## Build

```sh
./build.sh --list             # the images
./build.sh IMAGE              # for the host's arch
ARCH=amd64 ./build.sh IMAGE   # arm64 or amd64; another arch than the host's needs Docker to emulate it
```

Needs Docker and `jq`. Output: `IMAGE_ARCH.tar.zst`, `.sha256` and `.json` (its entry in the
catalog) in `out/` (`NAME=` sets the name).

> [!TIP]
> GitHub Actions builds every image for both arches, each on a runner of its own arch.

## Add an image

A release is a line in `images`, in its family's `config.json`, and one with a desktop is
another that extends it:

```json
"debian_14":      {"from": "debian:forky-slim", "distro": "Debian", "version": "14", "codename": "forky"},
"debian_14_mate": {"extends": "debian_14", "desktop": "MATE"}
```

| Key | |
|---|---|
| `from` | the Docker image to start from, the `Dockerfile`'s `BASE` |
| `extends` | another image of the file, whose keys it has too |
| `desktop` | one of the file's `desktops`, whose packages it gets |
| `packages` | more packages, with a desktop's |
| `args` | other build arguments |
| any other | goes into the catalog as it is: `distro`, `version`, `codename`, `lts` |

What a release needs done differently goes in the `Dockerfile`, by its `/etc/os-release`.
Only `debian` has desktops so far.

The arm64 images of Debian 13 and 14, Ubuntu 26.04 and Fedora have the package source of
[mesa-builder](https://github.com/relira-org/mesa-builder) too: the distro's Mesa, with the
back-end Relira's Native Adreno needs. A release it covers goes in the `Dockerfile`'s check.

## Release

The workflow publishes every image and an `index.json` in one release, which the app
reads from `releases/latest/download/`:

```json
{"schema": 2, "generated": "2026-10-25T00:00:00Z", "images": [
  {"distro": "Debian", "version": "13", "codename": "trixie", "description": "Debian 13 base image",
   "tags": ["systemd"],
   "arch": "amd64", "file": "debian_13_amd64.tar.zst", "sha256": "…", "size": 41943040},
  {"distro": "Debian", "version": "13", "codename": "trixie", "desktop": "MATE", "…": "…"}
]}
```

An entry is what `build.sh` writes: the image's keys in `config.json`, a `description`, the
family's `tags`, and `arch` (`arm64` or `amd64`), `file`, `sha256` and `size`. Each image has
one entry per arch, and the app takes those of its own.
