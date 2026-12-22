---
created: 2026-12-11T00:45:14+05:00
editorType: vim
author: ["Jeffrey Carpenter", "jeff@479831.xyz"]
tags:
    - firmware
    - ASU
    - netgear
    - r7000
    - asus
    - rt-ac68u
    - northstar FA offload
    - b43-next wifi
---

# Firmware images at openwrt.479831.xyz

- [OpenWRT Firmware & Packages Repo](https://openwrt.479831.xyz/)
- [OpenWRT Firmware & Packages Repo Public Key](https://openwrt.479831.xyz/public-key.pem)
- [OpenWRT Firmware & Packages Repo Public Key](https://openwrt.479831.xyz/openwrt-snapshots.pem)
- [OpenWRT Firmware & Packages Repo APK packages](https://openwrt.479831.xyz/customfeeds.list)
- [OpenWRT Firmware & Packages Repo APK distribution feed](https://openwrt.479831.xyz/distfeeds.list)

## NETGEAR R7000

- `curl -I https://openwrt.479831.xyz/snapshots/targets/bcm53xx/generic/openwrt-snapshot-r38716+5-b37e338a57-bcm53xx-generic-netgear_r7000-squashfs.chk`

```shell
HTTP/2 200
server: nginx
date: Fri, 11 Dec 2026 00:42:53 GMT
content-type: application/octet-stream
content-length: 9961530
last-modified: Thu, 10 Dec 2026 21:13:34 GMT
etag: "6b1b15fe-98003a"
accept-ranges: bytes
```

## ASUS RT-AC68U

- `curl -I https://openwrt.479831.xyz/snapshots/targets/bcm53xx/generic/openwrt-snapshot-r38716+5-b37e338a57-bcm53xx-generic-asus_rt-ac68u-squashfs.trx`

```shell
HTTP/2 200
server: nginx
date: Fri, 11 Dec 2026 00:43:23 GMT
content-type: application/octet-stream
content-length: 9961472
last-modified: Thu, 10 Dec 2026 21:15:56 GMT
etag: "6b1b168c-980000"
accept-ranges: bytes
```
