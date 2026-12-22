#!/usr/bin/env bash
#
# shellcheck shell=bash
#

#EXPERIMENTAL_CODE=1
# Desired hostname for the container
HOSTNAME_VAR="$(cat .name)"
BASEDIR="/var/lib/machines"
CONTAINERNAME="$(cat .name)"
TEMPDIR="${BASEDIR}/${CONTAINERNAME}"

check_systemd_container() {
    if command -v systemd-nspawn &> /dev/null; then
        echo "systemd-container capability (systemd-nspawn) is already available."
        return 0
    else
        echo "systemd-container capability (systemd-nspawn) is NOT available."
        return 1
    fi
}

install_systemd_container_debian() {
    apt-get -y update
    apt-get install -y systemd-container
}

install_systemd_container_arch() {
    pacman -Sy --noconfirm systemd
}

install_systemd_container_rhel() {
    if command -v dnf &> /dev/null; then
        dnf install -y systemd-container || echo "systemd-container package not available in dnf repositories"
    elif command -v yum &> /dev/null; then
        yum install -y systemd-container || echo "systemd-container package not available in yum repositories"
    else
        echo "dnf or yum package manager not found"
    fi
}

install_debian() {
    apt-get install -y debootstrap
}

install_arch() {
    pacman -Sy --noconfirm debootstrap
}

install_rhel() {
    if command -v dnf &> /dev/null; then
        dnf install -y debootstrap || echo "debootstrap not available in dnf repositories"
    elif command -v yum &> /dev/null; then
        yum install -y debootstrap || echo "debootstrap not available in yum repositories"
    else
        echo "dnf or yum package manager not found"
    fi
}

if [ -f /etc/os-release ]; then
    . /etc/os-release
else
    echo "/etc/os-release not found. Cannot detect OS."
    exit 1
fi

echo "Detected distribution: $ID"

if ! check_systemd_container; then
    echo "Attempting to install systemd-container capability..."
    case "$ID" in
        debian|ubuntu)
            install_systemd_container_debian
            ;;
        arch|manjaro)
            install_systemd_container_arch
            ;;
        rhel|centos|fedora|almalinux)
            install_systemd_container_rhel
            ;;
        *)
            echo "Unsupported distribution: $ID"
            exit 1
            ;;
    esac
fi

if command -v debootstrap &> /dev/null; then
    echo "debootstrap is already installed."
else
    echo "Installing debootstrap..."
    case "$ID" in
        debian|ubuntu)
            install_debian
            ;;
        arch|manjaro)
            install_arch
            ;;
        rhel|centos|fedora|almalinux)
            install_rhel
            ;;
        *)
            echo "Unsupported distribution: $ID"
            exit 1
            ;;
    esac
fi

if [ ! -d /etc/systemd/nspawn ]; then
    echo -n "Creating directory /etc/systemd/nspawn..."
    mkdir -p /etc/systemd/nspawn
    echo "done"
else
    echo "Directory /etc/systemd/nspawn already exists"
fi

if [ -d "$TEMPDIR" ]; then
    echo "Container directory $TEMPDIR already exists. Please remove it or choose a different name."
    exit 1
else
    echo -n "Creating container directory ${TEMPDIR}..."
    mkdir -p "$TEMPDIR"
    echo "done"
fi

# Set ownership and permissions
chown -R root:root "$TEMPDIR"
chmod 755 "$TEMPDIR"

echo -n "Bootstrapping minimal Debian filesystem in $TEMPDIR with essential packages..."
debootstrap --arch=amd64 --include=dbus,libpam-systemd,locales stable "$TEMPDIR" http://deb.debian.org/debian >/dev/null
echo "done"

echo -n "Setting hostname inside the container filesystem to '${HOSTNAME_VAR}'..."
echo "$HOSTNAME_VAR" > "$TEMPDIR/etc/hostname"
echo "done"

echo -n "Prepare locale.gen, generating locales and create locales.conf ..."
systemd-nspawn --settings=false -D "$TEMPDIR" /bin/bash -c 'sed -i "s@^# \(en_US*\)@\1@g" /etc/locale.gen' >/dev/null 2>&1
systemd-nspawn --settings=false -D "$TEMPDIR" /bin/bash -c 'locale-gen' > /dev/null 2>&1
systemd-nspawn --settings=false -D "$TEMPDIR" /bin/bash -c 'echo -e "LANG=en_US.UTF-8\nLC_ALL=en_US.UTF-8" > "/etc/default/locale.conf"' >/dev/null 2>&1
echo "done"

echo -n "Prepare bash.bashrc ..."
systemd-nspawn --settings=false -D "$TEMPDIR" /bin/bash -c 'echo -e "TZ=America/Chicago; export TZ\n" > "/etc/bash.bashrc"' >/dev/null 2>&1
systemd-nspawn --settings=false -D "$TEMPDIR" /bin/bash -c 'echo -e "LC_ALL=en_US.UTF-8; export LC_ALL\n" > "/etc/bash.bashrc"' >/dev/null 2>&1
systemd-nspawn --settings=false -D "$TEMPDIR" /bin/bash -c 'echo -e "EDITOR=vim; export EDITOR\n" > "/etc/bash.bashrc"' >/dev/null 2>&1
systemd-nspawn --settings=false -D "$TEMPDIR" /bin/bash -c 'echo -e "VISUAL=vim; export VISUAL\n" > "/etc/bash.bashrc"' >/dev/null 2>&1
systemd-nspawn --settings=false -D "$TEMPDIR" /bin/bash -c 'echo -e "PATH=/home/builder/openwrt.git/staging_dir/host/bin:$PATH\n" > "/etc/bash.bashrc"' >/dev/null 2>&1
systemd-nspawn --settings=false -D "$TEMPDIR" /bin/bash -c 'echo -e "CCACHE_DIR=/home/builder/.cache/ccache; export CCACHE_DIR\n" > "/etc/bash.bashrc"' >/dev/null 2>&1
echo "done"


echo -n "Installing packages inside container..."
systemd-nspawn -D "$TEMPDIR" /bin/bash -c 'apt install -y build-essential clang flex bison g++ gpg gcc-multilib g++-multilib python3-setuptools swig libncurses-dev zlib1g-dev gawk git gettext libssl-dev xsltproc rsync file wget vim unzip python3' > /dev/null 2>&1
echo "done"

echo -n "Installing additional packages inside container..."
systemd-nspawn -D "$TEMPDIR" /bin/bash -c 'apt install -y ccache curl htop jq ncdu zstd'
echo "done"

echo -n "Removing nano package inside container..."
systemd-nspawn -D "$TEMPDIR" /bin/bash -c 'apt -y remove nano'
echo "done"

echo -n "Creating non-privileged user 'builder' with home directory and default shell inside container..."
systemd-nspawn -D "$TEMPDIR" useradd -m -s /bin/bash builder > /dev/null 2>&1
echo "done"

# One final step must be done before ccache is actually used. The firmware 
# .config file must have the following options enabled:
# CONFIG_DEVEL=y
# CONFIG_CCACHE=y
# CONFIG_CCACHE_DIR=/home/builder/.cache/ccache
#
echo -n "Prepare ccache ..."
systemd-nspawn --settings=false -D "$TEMPDIR" /bin/bash -c 'mkdir -p /home/builder/.cache/ccache' >/dev/null 2>&1
systemd-nspawn --settings=false -D "$TEMPDIR" /bin/bash -c 'CCACHE_DIR=/home/builder/.cache/ccache ccache -M20G' >/dev/null 2>&1
echo "done"

echo -n "Adding banner message to /etc/profile to display on login shells for id 0 (root)..."
cat >> "$TEMPDIR/etc/profile" <<'EOF'

if [ "$(id -u)" -eq 0 ]; then
    echo '##########################################################'
    echo '# You are now inside the container                        #'
    echo '##########################################################'
    echo 'use the command'
    echo ''
    echo '    su - builder'
    echo ''
    echo 'to become the non-privileged user "builder".'
    echo '##########################################################'
fi
EOF
echo "done"

NSPAWN_FILE="/etc/systemd/nspawn/${CONTAINERNAME}.nspawn"
echo -n "Creating systemd-nspawn config file at $NSPAWN_FILE with hostname ${HOSTNAME_VAR}..."

cat > "$NSPAWN_FILE" <<EOF
[Exec]
Boot=true
PrivateUsers=no
Hostname=$HOSTNAME_VAR
 
[Network]
Private=no
VirtualEthernet=no
 
[Files]
EOF

if [ -n "$EXPERIMENTAL_CODE" ]; then
  systemd-nspawn --settings=false -D "$TEMPDIR" /bin/bash -c '
    cat >> "/home/builder/run.sh" <<EOF
  #!/bin/bash

  su builder
  cd /home/builder

  git clone https://github.com/egc112/Broadcom.git Broadcom.git
  git clone https://github.com/openwrt.git openwrt.git
  pushd Broadcom.git
  git checkout firmware-4-december
  popd

  pushd openwrt.git
  git checkout b37e338a57a3c
  git pull

  ARCH=bcm53xx
  wget https://downloads.openwrt.org/releases/${VERSION}/targets/${ARCH}/generic/config.buildinfo \
      -O .config

  echo "Patching..."
  #git format-patch patches/*.patch

  #echo nvram-fix-kit/diffconfig
  #cat ~/Broadcom.git/nvram-fix-kit/diffconfig >> \
  #    .config
  #echo b43-next-build-kit/diffconfig
  #cat ~/Broadcom.git/b43-next-build-kit/diffconfig >> \
  #    .config
  echo bcm53xx-performance-kit/diffconfig
  #cat ~/Broadcom.git/bcm53xx-performance-kit/diffconfig >> \
  #    .config

  ~/Broadcom.git/nvram-fix-kit/apply.sh .            # always, and first
  ~/Broadcom.git/b43-next-build-kit/apply.sh .       # optional: b43-next Wi-Fi
  ~/Broadcom.git/bcm53xx-performance-kit/apply.sh .

  ./scripts/feeds update -a && ./scripts/feeds install -a

  make defconfig && make -j10
  EOF
  '

  ls -lha /home/builder/run.sh
  #bash /home/builder/run.sh
fi

echo "done"
echo "Container directory '$TEMPDIR' set up and ready."
echo -e "\n\n##############################################################################\n"
echo "You can start the container machine with: machinectl start $CONTAINERNAME"
echo "To interact with it, use                : machinectl shell $CONTAINERNAME"
echo "                                          or"
echo "                                          machinectl shell builder@$CONTAINERNAME"
echo -e "\n##############################################################################\n"
