---
---

# README

## usage

docker run --interactive --rm --tty --ulimit 'nofile=1024:262144' --volume "$(pwd):/workdir" --workdir '/workdir' openwrt/sdk:imx-cortexa9-main /bin/bash

```shell
make bootstrap
make start
make shell
download
```

x86_64-main
openwrt/sdk:imx-cortexa9-main
[Docker Hub: openwrt/sdk](https://hub.docker.com/r/openwrt/sdk/tags?name=cortexa9)

docker build --rm --tag fa-offload-b43-next --file Dockerfile .

## reference links

[0]: https://openwrt.org/docs/guide-developer/toolchain/use-buildsystem
[1]: https://openwrt.org/docs/guide-user/virtualization/obtain.firmware.docker
