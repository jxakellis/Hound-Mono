#!/bin/bash
set -euo pipefail

# Timestamp function for log messages
TS() { date +"%Y-%m-%d %H:%M:%S"; }

echo
echo "BEGIN SCRIPT ($(TS))"
echo

# Ensure running as root
if [[ $EUID -ne 0 ]]; then
  echo "Re-executing with sudo..."
  exec sudo "$0"
fi

export DEBIAN_FRONTEND=noninteractive

# Function to wrap apt-get with standard options
APT_GET() {
  apt-get -o Dpkg::Options::="--force-confdef" \
          -o Dpkg::Options::="--force-confold" \
          "$@"
}

echo
echo "UPDATING PACKAGE LISTS ($(TS))"
echo
APT_GET update

echo
echo "UPGRADING PACKAGES ($(TS))"
echo
APT_GET -y full-upgrade

echo
echo "CLEANING UP ($(TS))"
echo
APT_GET -y autoremove --purge
APT_GET -y autoclean

echo
echo "CHECKING IF REBOOT IS REQUIRED ($(TS))"
echo
if [[ -f /var/run/reboot-required ]]; then
  echo "Reboot required. Rebooting now..."
  reboot
else
  echo "No reboot required."
fi

echo
echo "END SCRIPT ($(TS))"
echo
