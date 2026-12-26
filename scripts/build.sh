#!/bin/sh
#
# OpenWRT firmware build script
#
# shellcheck shell=sh
#
# SEE ALSO
# 1. Dockerfile.alpine
# 2. Dockerfile.debian
#

#DEBUG=1

# !! Additional patchsets to apply -- these were necessary modifications for
# !! me to successfully build firmware images back when the first generation
# !! of this project was done (the systemd container).
git apply --verbose \
  "/patches/0005-b43-next-Fix-missing-ssb.ko-symbols.patch" 2>/dev/null
git apply --verbose \
  "/patches/0006-Add-b43-next-firmware-for-ASUS-RT-AC68U.patch" 2>/dev/null

if [ -n "${CPU_CORES}" ]; then
  echo "CPU_CORES is set to ${CPU_CORES}. This will yield the following:"
  echo "MAKEFLAGS=-j${CPU_CORES}"
  echo
else
  echo "CPU_CORES is NOT set. This will yield the following:"
  echo "MAKEFLAGS=-j$(($(nproc)+1))"
  echo
fi

# The firmware build will likely fail when ran in parallel if this step
# is skipped!
if [ -z "${CPU_CORES}" ]; then
  make -j"$(($(nproc)+1))" V=s download "${OPENWRT_MAKE_FLAGS}"
else
  make -j"${CPU_CORES}" V=s download "${OPENWRT_MAKE_FLAGS}"
fi

# Now, build the full firmware image.
# Finally, we wrap up by producing a textual packages.md and
# ensure that our packages are all signed.
# FIXME(JEFF): Docker container fails to build somewhere in this run line...
if [ -z "${CPU_CORES}" ]; then
  make -j"$(($(nproc)+1))" V=s world "${OPENWRT_MAKE_FLAGS}" CONFIG_CCACHE=y CONFIG_CCACHE_DIR="${CCACHE_DIR}" 2>&1 | tee build.log | grep -i -E "^make.*(error|[12345]...Entering dir)"
else
  make -j"${CPU_CORES}" V=s world "${OPENWRT_MAKE_FLAGS}" CONFIG_CCACHE=y CONFIG_CCACHE_DIR="${CCACHE_DIR}" 2>&1 | tee build.log | grep -i -E "^make.*(error|[12345]...Entering dir)"
fi

if [ -n "$DEBUG" ]; then
  exit 0
fi

num_adb_count=$(find "${SDK_DIR}/bin" -type f -iname "*.adb" | wc -l)
if [ "$num_adb_count" -ge 3 ]; then
  sh /scripts/adbdump.sh 2>/dev/null
  sh /scripts/sign-packages.sh 2>/dev/null
fi

# 1. make V=s 2>&1 | tee build.log | grep -i -E "^make.*(error|[12345]...Entering dir)"
