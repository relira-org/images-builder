# Debian and Ubuntu rootfs for Relira, with a desktop or without
# Copyright (C) 2026 Tieu Long <long025733@gmail.com>

ARG BASE
FROM $BASE

ARG DEBIAN_FRONTEND=noninteractive
ENV TERM="xterm-256color"

RUN <<EOF
set -e
. /etc/os-release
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
    curl \
    wget \
    openssh-client \
    gnupg \
    sudo \
    whiptail \
    libatomic1

if [ "$ID" = ubuntu ]; then
    locale-gen en_US.UTF-8
    ln -sf /usr/share/zoneinfo/UTC /etc/localtime
else
    sed -i 's/^# *\(en_US.UTF-8 UTF-8\)/\1/' /etc/locale.gen
    locale-gen
fi
update-locale LANG=en_US.UTF-8
EOF

# Mesa with the back-end Native Adreno needs: https://github.com/relira-org/mesa-builder
RUN <<EOF
set -e
. /etc/os-release
case "$(dpkg --print-architecture):$VERSION_CODENAME" in
    arm64:trixie|arm64:forky|arm64:resolute) ;;
    *) exit 0 ;;
esac
site=https://relira.pages.dev/mesa

curl -fsSL --retry 3 -o /etc/apt/keyrings/relira-mesa.asc $site/relira-mesa.asc
cat > /etc/apt/sources.list.d/relira-mesa.sources <<SOURCES
Types: deb
URIs: $site
Suites: $VERSION_CODENAME/
Architectures: arm64
Signed-By: /etc/apt/keyrings/relira-mesa.asc
SOURCES

# Also when the distro has a newer one, which lacks the back-end
cat > /etc/apt/preferences.d/relira-mesa <<PIN
Package: *
Pin: release o=Relira
Pin-Priority: 990
PIN
EOF

# Packages to take from Debian's forky. lightdm 1.32 gives its session a VT and a
# /dev/ttyN, which pam_systemd refuses on a seat without VTs (no logind session, no
# session bus); forky's 1.33 does not.
ARG FORKY=
RUN <<EOF
set -e
[ -n "$FORKY" ] || exit 0
apt-get install -y --no-install-recommends debian-archive-keyring

cat > /etc/apt/sources.list.d/forky-lightdm.sources <<SOURCES
# lightdm 1.33, the first that runs without a VT; pinned in preferences.d. Only it: apt takes
# Ubuntu's packages for Debian's where their versions are the same, and would downgrade them.
Types: deb
URIs: http://deb.debian.org/debian
Suites: forky
Components: main
Include: $FORKY
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp
SOURCES

cat > /etc/apt/preferences.d/forky-lightdm <<PIN
Package: *
Pin: release n=forky
Pin-Priority: 100

Package: $FORKY
Pin: release n=forky
Pin-Priority: 990
PIN
EOF

ARG DESKTOP=
ARG PACKAGES=
RUN <<EOF
set -e
[ -n "$PACKAGES" ] || exit 0

# A desktop has its translations, but nothing that opens /usr/share/help
sed -i '/locale/d' /etc/dpkg/dpkg.cfg.d/*
echo 'path-exclude /usr/share/help/*' >> /etc/dpkg/dpkg.cfg.d/docker

case "$DESKTOP" in
MATE)
    # A scale of 0, the default, doubles everything on a dense screen.
    # Ubuntu's own panel layout needs applets that are not installed.
    # Middle-button emulation, on by default, is turned on as the Desktop's devices appear:
    # libinput loses the release of a button held then, for good.
    mkdir -p /usr/share/glib-2.0/schemas
    cat > /usr/share/glib-2.0/schemas/90-relira.gschema.override <<MATE
[org.mate.interface]
window-scaling-factor=1

[org.mate.peripherals-mouse]
middle-button-enabled=false

[org.mate.panel]
default-layout='default'
MATE
    ;;
KDE)
    # The greeter on KWin, as the session: no Xorg. xvfb is the X server sddm depends on
    mkdir -p /etc/sddm.conf.d /etc/xdg
    cat > /etc/sddm.conf.d/10-relira.conf <<SDDM
[General]
DisplayServer=wayland
GreeterEnvironment=QT_WAYLAND_SHELL_INTEGRATION=layer-shell

[Wayland]
CompositorCommand=kwin_wayland --drm --no-lockscreen --no-global-shortcuts --locale1

[Theme]
Current=breeze

# The user has no password to log in again with
[Autologin]
Relogin=true
SDDM
    # Nor to unlock the screen with: not when idle, not by hand (Meta+L)
    cat > /etc/xdg/kscreenlockerrc <<LOCK
[Daemon]
Autolock=false
LockOnResume=false
LOCK
    cat > /etc/xdg/kdeglobals <<KDE
[KDE Action Restrictions]
action/lock_screen=false
KDE
    # No file indexing: it reads the whole home, through UML
    cat > /etc/xdg/baloofilerc <<BALOO
[Basic Settings]
Indexing-Enabled=false
BALOO
    # The taskbar's default pins, without Discover: it is not installed
    d=/usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates
    mkdir -p $d
    cat > $d/relira-launchers.js <<JS
panels().forEach(panel => panel.widgets("org.kde.plasma.icontasks").forEach(tasks => {
    tasks.currentConfigGroup = ["General"];
    tasks.writeConfig("launchers", ["applications:systemsettings.desktop", "preferred://filemanager", "preferred://browser"]);
}));
JS
    ;;
esac

apt-get update
apt-get install -y --no-install-recommends $PACKAGES
EOF

RUN <<EOF
set -e
apt-get autoremove -y
apt-get clean
rm -rf /var/lib/apt/lists/*
rm -f /etc/machine-id /var/lib/dbus/machine-id
find /var/log -type f -delete

# Let services start automatically after apt install
rm -f /usr/sbin/policy-rc.d

mv /etc/dpkg/dpkg.cfg.d/docker-apt-speedup /etc/dpkg/dpkg.cfg.d/apt-speedup

# Remove Docker image tweaks so apt, dpkg and services behave like a normal install
rm -f /etc/apt/apt.conf.d/docker-* \
    /etc/dpkg/dpkg.cfg.d/docker
EOF

COPY <<EOF /etc/dpkg/dpkg.cfg.d/99-relira-exclusions
# Custom package exclusions
# Intended for systems using an externally managed kernel
path-exclude /boot/*
path-exclude /lib/modules/*
path-exclude /usr/lib/modules/*
path-exclude /usr/src/linux-headers-*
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
if id ubuntu >/dev/null 2>&1; then
    userdel -r ubuntu
fi
useradd -m -u 1000 -s /bin/bash -G sudo $USERNAME
echo "$USERNAME ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/$USERNAME
EOF

USER $USERNAME
WORKDIR /home/$USERNAME
CMD ["/bin/sh", "-c", "cd; exec bash -il"]
