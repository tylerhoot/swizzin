#!/bin/bash
# Ensures that dependencies are installed and corrects them if that is not the case.
# Component policy is in sources/functions/apt so Debian 13 (no software-properties-common)
# and deb822 sources stay in one place.

# Jammy still needs a toolchain PPA. add-apt-repository is an Ubuntu tool;
# Debian 13 removed the package that provides it.
if [[ $(_os_distro) == "ubuntu" && $(_os_codename) == "jammy" ]]; then
    if ! grep -s 'ubuntu-toolchain-r' /etc/apt/sources.list.d/ubuntu-toolchain-r-ubuntu-ppa-jammy.list 2> /dev/null | grep -q -v '^#'; then
        echo_info "Adding toolchain repo"
        if ! command -v add-apt-repository > /dev/null; then
            apt_install software-properties-common
        fi
        add-apt-repository -y ppa:ubuntu-toolchain-r/ppa >> ${log} 2>&1
        trigger_apt_update=true
    fi
fi

if apt_enable_distro_components; then
    trigger_apt_update=true
fi

if [[ $trigger_apt_update == "true" ]]; then
    apt_update
fi

# After the archive components exist, so coreutils-from-gnu is visible.
ensure_classic_userland

#space-separated list of required GLOBAL SWIZZIN dependencies (NOT application specific ones)
dependencies="whiptail git sudo curl wget lsof rsyslog fail2ban apache2-utils vnstat tcl tcl-dev build-essential dirmngr apt-transport-https bc uuid-runtime jq net-tools gnupg2 cracklib-runtime unzip ccze cron"

apt_install "${dependencies[@]}"

#shellcheck source=sources/functions/gcc
. /etc/swizzin/sources/functions/gcc
GCC_Jammy_Upgrade
