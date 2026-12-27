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

# shellcheck disable=SC2034
DEBUG=1
#SIGN_PACKAGES=1

ACTION="$1"
if [ -z "$ACTION" ]; then
  ACTION="help"
fi

print_usage() {
  script_name="$(basename "$0")"
	echo "./${script_name}.sh <ACTION> usage"
	echo
	echo "One of the following actions: "
  echo "  help, all, patch, download, world or sign_packages"
	echo
  echo "The default action is help. If the action is sign_packages,"
  echo "SIGN_PACKAGES=1 must be set."
  echo
  echo "Enable debugging by setting DEBUG=1."
  echo
}

setup_phase() {
  if [ -n "${CPU_CORES}" ]; then
    echo "CPU_CORES is set to ${CPU_CORES}. This will yield the following:"
    echo "MAKEFLAGS=-j${CPU_CORES}"
    echo
  else
    echo "CPU_CORES is NOT set. This will yield the following:"
    echo "MAKEFLAGS=-j$(($(nproc)+1))"
    echo
  fi
}

# !! Additional patchsets to apply -- these were necessary modifications for
# !! me to successfully build firmware images back when the first generation
# !! of this project was done (the systemd container).
patch_phase() {
  git apply --verbose \
    "/patches/0005-b43-next-Fix-missing-ssb.ko-symbols.patch" 2>/dev/null
  git apply --verbose \
  "/patches/0006-Add-b43-next-firmware-for-ASUS-RT-AC68U.patch" 2>/dev/null
}

# The firmware build will likely fail when ran in parallel if this step
# is skipped!
download_phase() {
  if [ -z "${CPU_CORES}" ]; then
    make -j"$(($(nproc)+1))" V=s download "${OPENWRT_MAKE_FLAGS}" 2>&1 | tee download.log | grep -i -E "^make.*(error|[12345]...Entering dir)"
  else
    make -j"${CPU_CORES}" V=s download "${OPENWRT_MAKE_FLAGS}" 2>&1 | tee download.log | grep -i -E "^make.*(error|[12345]...Entering dir)"
  fi
}

# Now, build the full firmware image.
# Finally, we wrap up by producing a textual packages.md and
# ensure that our packages are all signed.
# FIXME(JEFF): Docker container fails to build somewhere in this run line...
world_phase() {
  if [ -z "${CPU_CORES}" ]; then
    make -j"$(($(nproc)+1))" V=s world "${OPENWRT_MAKE_FLAGS}" CONFIG_CCACHE=y CONFIG_CCACHE_DIR="${CCACHE_DIR}" 2>&1 | tee build.log | grep -i -E "^make.*(error|[12345]...Entering dir)"
  else
    make -j"${CPU_CORES}" V=s world "${OPENWRT_MAKE_FLAGS}" CONFIG_CCACHE=y CONFIG_CCACHE_DIR="${CCACHE_DIR}" 2>&1 | tee build.log | grep -i -E "^make.*(error|[12345]...Entering dir)"
  fi
  # 1. make V=s 2>&1 | tee build.log | grep -i -E "^make.*(error|[12345]...Entering dir)"
}

sign_packages_phase() {
  num_adb_count=$(find "${SDK_DIR}/bin" -type f -iname "*.adb" | wc -l)
  if [ "$num_adb_count" -ge 3 ]; then
    sh /scripts/adbdump.sh 2>/dev/null
    sh /scripts/sign-packages.sh 2>/dev/null
  fi
}

setup_phase "$@"

case "$ACTION" in
  patch)
    patch_phase "$@"
    ;;
  download)
    download_phase "$@"
    ;;
  world)
    world_phase "$@"
    ;;
  sign|sign_packages)
    sign_packages_phase "$@"
    ;;
  all)
    patch_phase "$@"
    setup_phase "$@"
    download_phase "$@"
    world_phase "$@"
    if [ -n "$SIGN_PACKAGES" ]; then
      sign_packages_phase "$@"
    fi
    ;;
  --help|help)
    print_usage "$@"
    ;;
  *)
    print_usage "$@"
    ;;
esac

exit 0
