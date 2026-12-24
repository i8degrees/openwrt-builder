#!/bin/sh
#
#
# shellcheck shell=dash
#

# Future implementations will have to deal with the possibility of this 
# argument needing to be updated -- perhaps by the end-user or by auto-
# detection by reading the produced config.buildinfo file?
ARCH="arm_cortex-a9"
SDK_DIR="${HOME}/openwrt.git"
KEY_DIR="${SDK_DIR}"
PKG_DIR="$SDK_DIR/bin/packages/${ARCH}"

sign_packages() {
  sign_dir="$1"
  if [ -z "$sign_dir" ]; then
    return 22 # EINVAL
  fi

  if [ ! -d "${PKG_DIR}/${sign_dir}" ]; then
    return 2 # ENOENT
  fi

  echo "Signing packages at ${PKG_DIR}/${sign_dir} and storing the result in"
  echo "${PKG_DIR}/${sign_dir}/packages.adb"
  echo

  "$SDK_DIR/staging_dir/host/bin/apk" mkndx \
    --keys-dir "$KEY_DIR" \
    --sign "$KEY_DIR/private-key.pem" \
    --allow-untrusted \
    --output "$PKG_DIR/${sign_dir}/packages.adb" \
    "$PKG_DIR"/"${sign_dir}"/*.apk
}

sign_packages base
sign_packages luci
sign_packages packages

# Not implemented
#sign_packages routing
#sign_packages telephony
#sign_packages video

