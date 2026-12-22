#!/bin/sh
#
# Dump a textual representation of each package root where a packages.adb
# file is found. The resulting file will be named packages.md.
#
# shellcheck shell=dash
#

SDK_DIR="${HOME}/openwrt.git"
STAGING_DIR="${SDK_DIR}/staging_dir/host/bin"
APK_BIN="${STAGING_DIR}/apk"
OUTPUT_DIR="${SDK_DIR}/bin"

if [ ! -x "${APK_BIN}" ]; then
  echo "CRITICAL: Failed to find ${APK_BIN}..."
  echo
  exit 2
fi

echo "${APK_BIN} adbdump ${OUTPUT_DIR}/packages/arm_cortex-a9/base/packages.adb > ${OUTPUT_DIR}/packages/arm_cortex-a9/base/packages.md"
${APK_BIN} adbdump "${OUTPUT_DIR}/packages/arm_cortex-a9/base/packages.adb" > "${OUTPUT_DIR}/packages/arm_cortex-a9/base/packages.md"
echo

echo "${APK_BIN} adbdump ${OUTPUT_DIR}/packages/arm_cortex-a9/luci/packages.adb > ${OUTPUT_DIR}/packages/arm_cortex-a9/luci/packages.md"
${APK_BIN} adbdump "${OUTPUT_DIR}/packages/arm_cortex-a9/luci/packages.adb" > "${OUTPUT_DIR}/packages/arm_cortex-a9/luci/packages.md"
echo

echo "${APK_BIN} adbdump ${OUTPUT_DIR}/packages/arm_cortex-a9/packages/packages.adb > ${OUTPUT_DIR}/packages/arm_cortex-a9/packages/packages.md"
${APK_BIN} adbdump "${OUTPUT_DIR}/packages/arm_cortex-a9/packages/packages.adb" > "${OUTPUT_DIR}/packages/arm_cortex-a9/packages/packages.md"
echo

echo "${APK_BIN} adbdump ${OUTPUT_DIR}/targets/bcm53xx/generic/packages/packages.adb > ${OUTPUT_DIR}/targets/bcm53xx/generic/packages/packages.md"
${APK_BIN} adbdump "${OUTPUT_DIR}/targets/bcm53xx/generic/packages/packages.adb" > "${OUTPUT_DIR}/targets/bcm53xx/generic/packages/packages.md"
echo

exit 0

