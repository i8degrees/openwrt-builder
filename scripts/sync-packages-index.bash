#!/usr/bin/env bash
#
#
#
# shellcheck shell=bash
#

set -euo pipefail

# --- Configuration ---
SDK_DIR="$HOME/openwrt.git"
KEY_DIR="$HOME/openwrt-keys"
OPENWRT_VER="${SDK_DIR}/.version"
ARCH="arm_cortex-a9"
FEED_NAME="snapshots"

LOCAL_PKG_DIR="$SDK_DIR/bin/packages/$ARCH/$FEED_NAME"
APK_BIN="$SDK_DIR/staging_dir/host/bin/apk"

REMOTE_USER="openwrt"
REMOTE_HOST="https://openwrt.479831.xyz"
REMOTE_BASE="/srv/www/openwrt/www"
REMOTE_FEED_DIR="$REMOTE_BASE/$OPENWRT_VER/$ARCH/$FEED_NAME"

# 1. Clean old index and build fresh signed packages.adb
rm -f "$LOCAL_PKG_DIR/packages.adb"
"$APK_BIN" mkndx \
    --keys-dir "$KEY_DIR" \
    --sign "$KEY_DIR/private-key.pem" \
    --allow-untrusted \
    --output "$LOCAL_PKG_DIR/packages.adb" \
    "$LOCAL_PKG_DIR"/*.apk

# 2. Verify the index signature locally before uploading
"$APK_BIN" adbsign --check --keys-dir "$KEY_DIR" "$LOCAL_PKG_DIR/packages.adb"

# 3. Ensure remote directories exist and sync public key
ssh "$REMOTE_USER@$REMOTE_HOST"
mkdir -p "$REMOTE_FEED_DIR"
rsync -az "$SDK_DIR/public-key.pem" "$REMOTE_USER@$REMOTE_HOST:$REMOTE_BASE/public-key.pem"
rsync -az "$SDK_DIR/files/etc/apk/repositories.d/distfeeds.list" "$REMOTE_USER@$REMOTE_HOST:$REMOTE_BASE/distfeeds.list"
rsync -az "$SDK_DIR/files/etc/apk/repositories.d/customfeeds.list" "$REMOTE_USER@$REMOTE_HOST:$REMOTE_BASE/customfeeds.list"

# 4. Sync .apk files first, then upload packages.adb last (--delay-updates)
#    This prevents clients from pulling a new index before new .apk files exist
rsync -avz --delete --delay-updates \
    --include="packages.adb" \
    --include="*.apk" \
    --exclude="*" \
    "$LOCAL_PKG_DIR/" "$REMOTE_USER@$REMOTE_HOST:$REMOTE_FEED_DIR/"

echo "Repository published successfully to https://$REMOTE_HOST/$OPENWRT_VER/$ARCH/$FEED_NAME/"

