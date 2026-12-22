#!/bin/sh
#
#
# shellcheck shell=dash
#

SDK_DIR="${HOME}/openwrt.git"
KEY_DIR="$HOME/openwrt-keys"
PKG_DIR="$SDK_DIR/bin/packages/arm_cortex-a9"

"$SDK_DIR/staging_dir/host/bin/apk" mkndx \
    --keys-dir "$KEY_DIR" \
    --sign "$KEY_DIR/private-key.pem" \
    --allow-untrusted \
    --output "$PKG_DIR/packages.adb" \
    "$PKG_DIR"/*.apk

