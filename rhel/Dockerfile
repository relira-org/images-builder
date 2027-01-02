# RHEL family (Rocky, AlmaLinux, CentOS Stream) and Fedora base rootfs for Relira
# Copyright (C) 2026 Tieu Long <long025733@gmail.com>

# The image is only the build host: as debootstrap, dnf installs into an empty root
ARG BASE
FROM $BASE AS build

RUN <<EOF
set -e
. /etc/os-release
release=${VERSION_ID%%.*}
# The host's repositories, and with them its keys
host="--setopt=reposdir=/etc/yum.repos.d --setopt=varsdir=/etc/dnf/vars"
packages="$ID-release dnf"
case "$ID" in
    centos) packages="centos-stream-release dnf" ;;
    fedora) packages="fedora-release dnf5" host=--use-host-config ;;
esac
# In shadow-utils from 10 on
[ "$release" -ge 10 ] || packages="$packages passwd"

mkdir /r
dnf -y --installroot=/r --releasever=$release $host \
    --nodocs --setopt=install_weak_deps=False install $packages \
    systemd \
    systemd-udev \
    dbus \
    NetworkManager \
    iproute \
    iputils \
    usbutils \
    kmod \
    procps-ng \
    util-linux \
    gawk \
    shadow-utils \
    hostname \
    rootfiles \
    findutils \
    bash-completion \
    glibc-langpack-en \
    ca-certificates \
    curl \
    wget \
    openssh-clients \
    gnupg2 \
    sudo \
    nano \
    less \
    tar \
    gzip \
    unzip \
    xz \
    zstd \
    ncurses \
    which \
    file \
    lsof \
    libatomic

rm -rf /r/var/cache/dnf /r/var/cache/libdnf5 /r/var/log/*
rm -f /r/etc/machine-id
EOF

FROM scratch
COPY --from=build /r/ /

ENV TERM="xterm-256color"

RUN <<EOF
set -e
echo LANG=en_US.UTF-8 > /etc/locale.conf
ln -sf /usr/share/zoneinfo/UTC /etc/localtime
# Failed under the installroot; else the first boot builds it
systemd-hwdb update
touch /var/log/lastlog
EOF

# Mesa with the back-end Native Adreno needs: https://github.com/relira-org/mesa-builder
RUN <<EOF
set -e
. /etc/os-release
[ "$ID:$(uname -m)" = fedora:aarch64 ] || exit 0
site=https://relira.pages.dev/mesa
key=/etc/pki/rpm-gpg/RPM-GPG-KEY-relira-mesa

curl -fsSL --retry 3 -o $key $site/relira-mesa.asc
rpm --import $key
# Before Fedora's own (99), and no error in a release it is not built for
cat > /etc/yum.repos.d/relira-mesa.repo <<REPO
[relira-mesa]
name=Mesa for Relira
baseurl=$site/fedora-\$releasever
gpgcheck=1
gpgkey=file://$key
priority=10
skip_if_unavailable=True
REPO
EOF

# Relira gives eth0 its address before boot, which NetworkManager keeps as it is (an external connection): no profile.
COPY <<EOF /etc/NetworkManager/conf.d/relira.conf
[main]
no-auto-default=*
dns=none
rc-manager=unmanaged
hostname-mode=none

[keyfile]
unmanaged-devices=except:interface-name:eth0
EOF

# Mask unneeded services
RUN <<EOF
systemctl mask \
    NetworkManager-wait-online.service \
    systemd-firstboot.service \
    systemd-homed-firstboot.service \
    watchdog-mux.service
EOF

ARG USERNAME=droid
RUN <<EOF
set -e
useradd -m -u 1000 -s /bin/bash -G wheel $USERNAME
echo "$USERNAME ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/$USERNAME
EOF

USER $USERNAME
WORKDIR /home/$USERNAME
CMD ["/bin/sh", "-c", "cd; exec bash -il"]
