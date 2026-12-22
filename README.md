---
created: 2026-12-04T12:37:14+05:00
modified: 2026-12-22T00:48:37+05:00
---

# README

*WIP* Documentation for this project will come once I have verified that the Docker containers produce an identical
output as did the `systemd-container` scripts.

## usage

```shell
make bootstrap
make start
make shell
download
```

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
