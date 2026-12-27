---
created: 2026-12-04T12:37:14+05:00
modified: 2026-12-22T00:48:37+05:00
---

# README

*WIP* Documentation for this project will come once I have verified that the Docker containers produce an identical
output as did the `systemd-container` scripts.

## usage

- The files inside this repository at `./files/` must be copied over to the platform's filesystem after one upgrades the firmware image using the builder contained here. This issue will be resolved once I have setup the ASU server that is planned.

You may watch the progress of the firmware build with:

```shell
tail -f download.log build.log
```

A successful firmware build will have a complete tree in `bin` that looks something like this:

```shell
# tree -P *trx* -P *b43-next* -P *bom.cdx.json* -P *.adb -P *imagebuilder* bin/
bin/
├── packages
│   └── arm_cortex-a9
│       ├── base
│       │   ├── packages.adb
│       │   └── Packages.bom.cdx.json
│       ├── luci
│       │   ├── packages.adb
│       │   └── Packages.bom.cdx.json
│       ├── packages
│       │   ├── packages.adb
│       │   └── Packages.bom.cdx.json
│       ├── routing
│       ├── telephony
│       └── video
└── targets
    └── bcm53xx
        └── generic
            ├── openwrt-imagebuilder-SNAPSHOT-bcm53xx-generic.Linux-x86_64.md
            ├── openwrt-imagebuilder-SNAPSHOT-bcm53xx-generic.Linux-x86_64.tar.zst
            ├── openwrt-snapshot-r38716-b37e338a57-bcm53xx-generic-asus_rt-ac68u-initramfs.trx
            ├── openwrt-snapshot-r38716-b37e338a57-bcm53xx-generic-asus_rt-ac68u-squashfs.trx
            ├── openwrt-snapshot-r38716-b37e338a57-bcm53xx-generic.bom.cdx.json
            ├── openwrt-snapshot-r38716-b37e338a57-bcm53xx-generic-netgear_r7000-initramfs.trx
            └── packages
                ├── kmod-b43-next-6.18.66.2026.12.04~c71b6c0d-r1.apk
                ├── otrx-2025.11.11~c42a3bc5-r1.apk
                ├── packages.adb
                └── Packages.bom.cdx.json

13 directories, 16 files
```

This repository contains files that are persisted throughout multiple runs of the firmware build.

- A directory, `bin`
- A directory, `dl`
- A file, `build.log`
- A file, `download.log`
- A docker volume named `openwrt-ccache`

### systemd container

```shell
make -f Makefile.systemd bootstrap
make -f Makefile.systemd start
make -f Makefile.systemd stop
make -f Makefile.systemd shell
make -f Makefile.systemd download
```

### docker container

```shell
make help
```

Build the OpenWRT firmware using the Alpine Linux distribution for all `bcm53xx` target devices:

```shell
# This is the default when OPENWRT_DEVICE is not set.
OPENWRT_DEVICE=bcm53xx make build_alpine
```

Build the firmware using the Alpine Linux distribution container for just the ASUS `RT-AC68`:

```shell
OPENWRT_DEVICE=ac68u make build_alpine
```

Build the firmware using the Debian Linux distribution container for just the NETGEAR `R7000`:

```shell
OPENWRT_DEVICE=r7000 make build_debian
```

Build the default firmware using both the Debian and Alpine Linux distribution
containers:

```shell
make build
```

#### push

**NOTE**: This operation potentially requires authentication against the
Docker registry that is setup in your Docker's `config.json`. This path varies
depending on your specific setup.

```shell
make push
```

#### Rootless Docker

##### buildx target

`make buildx` - This optional target configuration can be used to utilize the full capabilities of [BuildKit][100] -- run parallized steps and use advanced caching that the legacy `docker build` engine cannot support.

**Arch Linux**: `sudo pacman -S qemu-user-static qemu-user-static-binfmt`

**Debian Linux**: `sudo apt-get update && sudo apt-get install -y qemu-user-static binfmt-support`

- `sudo systemctl restart systemd-binfmt`

`sudo modprobe binfmt_misc`

Check `/proc/sys/fs/binfmt_misc/` on your host (e.g., `ls /proc/sys/fs/binfmt_misc/`). Once `qemu-*` entries appear there with the `F` (fix-binary) flag enabled, `docker buildx` in rootless mode will automatically detect and use them without needing `tonistiigi/binfmt`.

### bind mounts

`bin` - *WIP*
`build.log` - *WIP*
`download.log` - *WIP*
`dl` - *WIP*
`keys` - *WIP*
``

### volumes

`openwrt-ccache` - *WIP*

### scripts

`./scripts/gen-package-key.sh` - *WIP*

## reference links

[0]: https://openwrt.org/docs/guide-developer/toolchain/use-buildsystem
[1]: https://openwrt.org/docs/guide-user/virtualization/obtain.firmware.docker
[2]: https://hub.docker.com/r/openwrt/sdk/tags?name=cortexa9
[100]: https://docs.docker.com/build/concepts/overview/

## scratchpad

```
x86_64-main
openwrt/sdk:imx-cortexa9-main
```

```shell
docker run --interactive --rm --tty --ulimit 'nofile=1024:262144' --volume "$(pwd):/workdir" --workdir '/workdir' openwrt/sdk:imx-cortexa9-main /bin/bash
```

[Docker Hub: openwrt/sdk][2]
[OpenWRT Wiki: Build System Usage](https://openwrt.org/docs/guide-developer/toolchain/use-buildsystem)

```shell
# pre-download all source code for all dependencies; !! **this will enable
# multi-core compilation to succeed.** !!
make -j4 download
make world
# generate a summary of the image in JSON format; outputs to
# <BUILD_DIR>/profiles.json
make json_overview_image_info
# calc checksums for generated files; outputs to <BIN_DIR>/sha256sums
make checksum
# removes compiled binaries (firmware, kernel & packages); this is almost
# always the target you will want
make clean
# removes toolchain target-specific binaries; this should only be done when
# the underlying compiler changes, i.e.: musl or gcc modifications.
make targetclean
# removes **everything**, including .config and compiled config tools, etc
make distclean
```
