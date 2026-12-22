#!/bin/sh
#
#
# shellcheck shell=dash
#

SIGN_KEYS_DIR="${HOME}/openwrt-keys"
SDK_DIR="${HOME}/openwrt.git"

cp "${SIGN_KEYS_DIR}/private-key.pem" \
  "$SDK_DIR/private-key.pem"
cp "${SIGN_KEYS_DIR}/public-key.pem" \
  "$SDK_DIR/public-key.pem"

echo "You must ensure that CONFIG_SIGNED_PACKAGES=y is \n"
echo "present in ${SDK_DIR}/.config.\n"
echo
echo "Run make package/index\n"
echo
echo "OpenWrt will automatically generates signed packages.adb"
echo "files across your output directories." 

#(Tip: If you ever rotate your signing key, delete existing packages.adb and index.json files first, as make package/index skips re-signing feeds whose .apk timestamps haven't changed.)

