# Raspberry Pi OS (64-bit, Debian 13 trixie) base rootfs for Relira
# Copyright (C) 2026 Tieu Long <long025733@gmail.com>

# As pi-gen's arm64 branch: Debian plus Raspberry Pi's archive, whose builds replace
# some of Debian's. No kernel, firmware or EEPROM packages: Relira has its own kernel.
FROM debian:13-slim

ARG DEBIAN_FRONTEND=noninteractive
ENV TERM="xterm-256color"

# pi-gen's copy of the archive's key (CF8A1AF502A2AA2D763BAE7E82B129927FA3303E), until
# the package of the same name takes the file over and keeps it up to date
COPY raspberrypi-archive-keyring.pgp /usr/share/keyrings/

COPY <<EOF /etc/apt/sources.list.d/raspi.sources
Types: deb
URIs: http://archive.raspberrypi.com/debian/
Suites: trixie
Components: main
Signed-By: /usr/share/keyrings/raspberrypi-archive-keyring.pgp
EOF

RUN <<EOF
set -e
sed -i 's/^Components: main$/Components: main contrib non-free non-free-firmware/' \
    /etc/apt/sources.list.d/debian.sources
apt-get update
apt-get dist-upgrade -y
apt-get install -y --no-install-recommends \
    raspberrypi-archive-keyring \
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
    procps \
    xz-utils \
    unzip \
    zstd \
    nano \
    less \
    busybox \
    ca-certificates \
    curl \
    wget \
    openssh-client \
    gnupg \
    sudo \
    whiptail

sed -i 's/^# *\(en_US.UTF-8 UTF-8\)/\1/' /etc/locale.gen
locale-gen
update-locale LANG=en_US.UTF-8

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
rm -f /etc/apt/apt.conf.d/docker-* \
    /etc/dpkg/dpkg.cfg.d/docker
EOF

COPY <<EOF /etc/dpkg/dpkg.cfg.d/99-relira-exclusions
# Custom Debian package exclusions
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

# Mask unneeded services
RUN <<EOF
systemctl mask \
    systemd-networkd-wait-online.service \
    watchdog-mux.service
EOF

ARG USERNAME=droid
RUN <<EOF
set -e
useradd -m -u 1000 -s /bin/bash -G sudo $USERNAME
echo "$USERNAME ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/$USERNAME
EOF

USER $USERNAME
WORKDIR /home/$USERNAME
CMD ["/bin/sh", "-c", "cd; exec bash -il"]
