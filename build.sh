#!/usr/bin/env bash
# Builds a Relira rootfs: an image of a FAMILY/config.json -> out/NAME.tar.zst
# Usage: [ARCH=arm64|amd64] ./build.sh debian_13
#        ./build.sh --list
# ARCH defaults to the host's; another one needs Docker able to run it (emulation).

set -euo pipefail

cd "$(dirname "$0")"
case "${1:-}" in
    --list) exec jq -r '.images | keys_unsorted[]' */config.json ;;
    ''|-*) echo "usage: [ARCH=arm64|amd64] $0 IMAGE | --list" >&2; exit 1 ;;
esac
DISTRO=$1
case "${ARCH:-$(uname -m)}" in
    arm64|aarch64) ARCH=arm64 ;;
    amd64|x86_64) ARCH=amd64 ;;
    *) echo "ARCH must be arm64 or amd64, not ${ARCH:-$(uname -m)}" >&2; exit 1 ;;
esac
NAME="${NAME:-${DISTRO}_$ARCH}"
OUT="$PWD/out"
TAG="relira-rootfs:$NAME"

# The image's folder, build arguments and catalog entry, from its family's config.json
image=$(jq -n --arg name "$DISTRO" '
    def full($config):
        if .extends then
            ($config.images[.extends] // error("no image \(.extends)") | full($config)) * del(.extends)
        else . end;

    (first(inputs | select(.images[$name])) // error("no image \($name)")) as $config
    | $config.images[$name] | full($config)
    | ([.distro, .version | values] | join(" ")) as $label
    | {
        dir: (input_filename | rtrimstr("/config.json")),
        args: ({BASE: .from} + .args + (if .desktop then {
            DESKTOP: .desktop,
            PACKAGES: (($config.desktops[.desktop] // error("no desktop \(.desktop)")) + .packages | join(" "))
        } else {} end)),
        entry: ({distro, version: "", codename: ""} + del(.from, .args, .packages) + {
            description: "\($label) \(if .desktop then "with the \(.desktop) desktop" else "base image" end)",
            tags: $config.tags
        })
    }' */config.json)

args=()
while IFS= read -r arg; do
    args+=(--build-arg "$arg")
done < <(jq -r '.args | to_entries[] | select(.value) | "\(.key)=\(.value)"' <<< "$image")
docker build --platform "linux/$ARCH" ${args[@]+"${args[@]}"} -t "$TAG" "$(jq -r .dir <<< "$image")"

mkdir -p "$OUT"
rm -f "$OUT/$NAME.tar" "$OUT/$NAME.tar.zst" "$OUT/$NAME.sha256" "$OUT/$NAME.json"
cid=$(docker create --platform "linux/$ARCH" "$TAG")
trap 'docker rm -f "$cid" >/dev/null' EXIT

# Extracted as root in Linux so ownership and modes survive
docker export "$cid" > "$OUT/$NAME.tar"

docker run --rm -i -v "$OUT:/out" \
    -e DEBIAN_FRONTEND=noninteractive -e NAME="$NAME" -e DISTRO="$DISTRO" -e OWNER="$(id -u):$(id -g)" \
    debian:13-slim bash -euo pipefail -s <<'BUILD'
apt-get update -qq
apt-get install -y -qq --no-install-recommends zstd >/dev/null
mkdir /r
# --xattrs: file capabilities live in xattrs
tar -x -p --numeric-owner --xattrs --xattrs-include='*' -C /r -f "/out/$NAME.tar"
rm -f "/out/$NAME.tar"

# prevent being detected as a docker container
[ -f /r/.dockerenv ] && rm /r/.dockerenv

echo "localhost" > /r/etc/hostname

cat > /r/etc/hosts <<'HOSTS'
127.0.0.1   localhost
::1         localhost ip6-localhost ip6-loopback
ff02::1     ip6-allnodes
ff02::2     ip6-allrouters
HOSTS

chmod 644 /r/etc/hostname /r/etc/hosts /r/etc/resolv.conf

# Alpine has no systemd
case "$DISTRO" in
    alpine*) ;;
    *)
        mkdir -p /r/etc/systemd/journald.conf.d
        cat > /r/etc/systemd/journald.conf.d/relira.conf <<'JOURNALD'
[Journal]
#Storage=volatile
RuntimeMaxUse=64M
SystemMaxUse=64M
JOURNALD
        ;;
esac

# tmux older than 3.8 defaults to mouse off; Relira's wheel and touch scroll need it on
case "$DISTRO" in
    fedora_*|opensuse_tumbleweed*|arch_linux*) ;;
    *) printf '%s\n' '# tmux 3.8 turns mouse on by default; this is for older tmux' \
           'set -g mouse on' > /r/etc/tmux.conf ;;
esac

cat > /r/etc/profile.d/relira-first-login.sh <<'FIRST_LOGIN'
MARKER="$HOME/.local/.first-login-done"
if [ ! -e "$MARKER" ]; then
    [ 0 != "$(id -u)" ] && {
        printf '%s\n' "To set password:  sudo passwd \$USER"
        printf '%s\n'
    }
	mkdir -p $HOME/.local
    : > "$MARKER"
fi
FIRST_LOGIN

echo "rootfs: $(du -sh /r | cut -f1)"

tar -c --numeric-owner --xattrs --xattrs-include='*' --acls \
    --sort=name -C /r . \
    | zstd -q --ultra -22 -T0 -c > "/out/$NAME.tar.zst"

chown "$OWNER" "/out/$NAME.tar.zst"
BUILD

(cd "$OUT" && shasum -a 256 "$NAME.tar.zst" > "$NAME.sha256")
jq --arg arch "$ARCH" --arg file "$NAME.tar.zst" --arg sha256 "$(cut -d' ' -f1 "$OUT/$NAME.sha256")" \
    --argjson size "$(wc -c < "$OUT/$NAME.tar.zst")" \
    '.entry + {$arch, $file, $sha256, $size}' <<< "$image" > "$OUT/$NAME.json"
ls -lsh "$OUT"
