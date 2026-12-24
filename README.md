---
created: 2026-12-04T12:37:14+05:00
modified: 2026-12-22T00:48:37+05:00
---

# README

*WIP* Documentation for this project will come once I have verified that the Docker containers produce an identical
output as did the `systemd-container` scripts.

## usage

- The files inside this repository at `./files/` must be copied over to the platform's filesystem after one upgrades the firmware image using the builder contained here. This issue will be resolved once I have setup the ASU server that is planned.

### systemd container

```shell
make -f Makefile.systemd bootstrap
make -f Makefile.systemd start
make -f Makefile.systemd stop
make -f Makefile.systemd shell
make -f Makefile.systemd download
```

### docker container

## reference links

[0]: https://openwrt.org/docs/guide-developer/toolchain/use-buildsystem
[1]: https://openwrt.org/docs/guide-user/virtualization/obtain.firmware.docker
[2]: https://hub.docker.com/r/openwrt/sdk/tags?name=cortexa9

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
```
