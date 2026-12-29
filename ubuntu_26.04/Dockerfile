# Ubuntu 26.04 LTS (resolute) base rootfs for Relira
# Copyright (C) 2026 Tieu Long <long025733@gmail.com>

FROM ubuntu:26.04

ARG DEBIAN_FRONTEND=noninteractive
ENV TERM="xterm-256color"

RUN <<EOF
set -e
apt-get update
apt-get install -y --no-install-recommends \
    systemd-sysv \
    udev \
    kmod \
    dbus \
    libpam-systemd \
    bash-completion \
    iproute2 \
    iputils-ping \
    usbutils \
    locales \
    tzdata \
    procps \
    xz-utils \
    unzip \
    zstd \
    nano \
    less \
    busybox \
    ca-certificates \
    debian-archive-keyring \
    curl \
    wget \
    openssh-client \
    gnupg \
    sudo \
    whiptail \
    libatomic1

locale-gen en_US.UTF-8
update-locale LANG=en_US.UTF-8
ln -sf /usr/share/zoneinfo/UTC /etc/localtime

apt-get autoremove -y
apt-get clean
rm -rf /var/lib/apt/lists/*
rm /etc/machine-id
rm /var/lib/dbus/machine-id
find /var/log -type f -delete

# Let services start automatically after apt install
rm -f /usr/sbin/policy-rc.d

mv /etc/dpkg/dpkg.cfg.d/docker-apt-speedup /etc/dpkg/dpkg.cfg.d/apt-speedup

# Remove Docker image tweaks so apt, dpkg and services behave like a normal install
rm -f /usr/sbin/policy-rc.d \
      /etc/apt/apt.conf.d/docker-*
EOF

COPY <<EOF /etc/dpkg/dpkg.cfg.d/99-relira-exclusions
# Custom package exclusions
# Intended for systems using an externally managed kernel
path-exclude /boot/*
path-exclude /lib/modules/*
path-exclude /usr/lib/modules/*
path-exclude /usr/src/linux-headers-*
EOF

COPY <<EOF /etc/systemd/journald.conf.d/relira.conf
[Journal]
#Storage=volatile
RuntimeMaxUse=64M
SystemMaxUse=64M
EOF

# lightdm 1.32 gives its session a VT and a /dev/ttyN, which pam_systemd refuses on a
# seat without VTs (no logind session, no session bus). 1.33 does not; take it from
# Debian's forky (Ubuntu 26.04 has none; its libraries already satisfy the package).
COPY <<EOF /etc/apt/sources.list.d/forky-lightdm.sources
Types: deb
URIs: http://deb.debian.org/debian
Suites: forky
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp
EOF

COPY <<EOF /etc/apt/preferences.d/forky-lightdm
Package: *
Pin: release n=forky
Pin-Priority: 100

Package: lightdm lightdm-gtk-greeter liblightdm-gobject-1-0
Pin: release n=forky
Pin-Priority: 990
EOF

# Mask unneeded services
RUN <<EOF
systemctl mask \
    systemd-networkd-wait-online.service \
    watchdog-mux.service
EOF

ARG USERNAME=droid
RUN <<EOF
set -e
userdel -r ubuntu
useradd -m -u 1000 -s /bin/bash -G sudo $USERNAME
echo "$USERNAME ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/$USERNAME
EOF

USER $USERNAME
WORKDIR /home/$USERNAME
CMD ["/bin/sh", "-c", "cd; exec bash -il"]
