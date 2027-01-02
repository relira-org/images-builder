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

A release is a line in `images`, in its family's `config.json`:

```json
"debian_14": {"from": "debian:forky-slim", "distro": "Debian", "version": "14", "codename": "forky"}
```

| Key | |
|---|---|
| `from` | the Docker image to start from, the `Dockerfile`'s `BASE` |
| `args` | other build arguments |
| any other | goes into the catalog as it is: `distro`, `version`, `codename`, `lts` |

What a release needs done differently goes in the `Dockerfile`, by its `/etc/os-release`.

## Release

The workflow publishes every image and an `index.json` in one release, which the app
reads from `releases/latest/download/`:

```json
{"schema": 2, "generated": "2026-10-25T00:00:00Z", "images": [
  {"distro": "Debian", "version": "13", "codename": "trixie", "description": "Debian 13 base image",
   "tags": ["systemd"],
   "arch": "amd64", "file": "debian_13_amd64.tar.zst", "sha256": "…", "size": 41943040}
]}
```

An entry is what `build.sh` writes: the image's keys in `config.json`, a `description`, the
family's `tags`, and `arch` (`arm64` or `amd64`), `file`, `sha256` and `size`. Each image has
one entry per arch, and the app takes those of its own.
