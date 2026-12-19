#!/usr/bin/env bash

#####################################################
# Created by Afiniel for Yiimpool use...
#####################################################
# Needs to be ran after the first reboot of the system after permissions are set
#####################################################

source /etc/yiimpool.conf
source /etc/functions.sh

sleep 5
hide_output yiimp checkup

# Prevents error when trying to log in to admin panel the first time...

sudo touch $STORAGE_ROOT/yiimp/site/log/debug.log
sudo chown -R www-data:www-data $STORAGE_ROOT/yiimp/site/log
sudo chmod 2775 $STORAGE_ROOT/yiimp/site/log
sudo chmod 664 $STORAGE_ROOT/yiimp/site/log/debug.log
# PHP (www-data) and the cron jobs (admin user, in group www-data) both write here
sudo setfacl -R -m g:www-data:rwX $STORAGE_ROOT/yiimp/site/log
sudo setfacl -d -m g:www-data:rwX $STORAGE_ROOT/yiimp/site/log

# Passwordless sudo was needed while installing and for the root steps above. From now on
# sudo asks for the admin's password, except for what the pool runs unattended: commands
# as www-data (the yiimp tool) and restarting nginx (the cron job). Skipped for an account
# with no usable password, which would otherwise be locked out of root.
_me=$(whoami)
_sudoers="/etc/sudoers.d/${_me}"
if [ "${_me}" != "root" ] && sudo test -f "${_sudoers}" && sudo grep -q 'NOPASSWD:ALL' "${_sudoers}"; then
    if [ "$(sudo passwd -S "${_me}" 2>/dev/null | awk '{print $2}')" = "P" ]; then
        _tmp=$(mktemp)
        cat > "${_tmp}" <<SUDOEOF
# YiimPool: sudo asks for ${_me}'s password; passwordless only for what runs unattended.
# To go back to passwordless sudo: ${_me} ALL=(ALL) NOPASSWD:ALL
${_me} ALL=(ALL:ALL) ALL
${_me} ALL=(www-data) NOPASSWD: ALL
${_me} ALL=(root) NOPASSWD: /usr/sbin/service nginx start, /usr/sbin/service nginx stop, /usr/sbin/service nginx restart
SUDOEOF
        if sudo visudo -cf "${_tmp}" >/dev/null 2>&1; then
            sudo install -m 0440 -o root -g root "${_tmp}" "${_sudoers}"
        fi
        rm -f "${_tmp}"
    fi
fi

# Delete me no longer needed after it runs the first time

sudo rm -r $STORAGE_ROOT/yiimp/first_boot.sh
cd $HOME/Yiimpoolv1/yiimp_single || exit 1