#!/bin/sh
#
#
# shellcheck shell=dash
#

SDK_DIR="${HOME}/openwrt.git"
SIGN_KEYS_DIR=${SDK_DIR}

echo "You must ensure that CONFIG_SIGNED_PACKAGES=y is"
echo "present in ${SDK_DIR}/.config."
echo
echo "Run make package/index"
echo
echo "OpenWrt will automatically generates signed packages.adb"
echo "files across your output directories." 
echo
echo "Tip: If you ever rotate your signing key, delete existing"
echo "packages.adb and index.json files first, as make package/index skips"
echo "re-signing feeds whose .apk timestamps haven't changed."
echo

