
VERSION ?= $(shell cat .version)
TAG ?= $(shell cat .name)
REDIST_DIR ?= $(shell pwd)/dist

all: help

help:
	@echo -e "$(TAG) v$(VERSION) usage"
	@echo
	@echo -e "This project is inspired by and thanks to the openwrt build guide"
	@echo -e "at https://openwrt.org/docs/guide-developer/toolchain/nspawn"
	@echo
	@echo -e "One of the following commands:"
	@echo -e "  on, down, off, list, status, shell, backup, restore, download"
	@echo
	@echo -e "NOTE: All targets here require sudo privileges!"
	@echo
	@echo -e "The $(TAG) systemd container can be setup by using the"
	@echo -e "bootstrap target -- make bootstrap."
	@echo
	@echo -e "The user login is builder and the password is builder. Use su to"
	@echo -e "switch from root to builder or vice versa."
	@echo
	@echo -e "Lastly, as the builder user, you will want to clone the openwrt"
	@echo -e "git repo:"
	@echo
	@echo -e "git clone https://github.com/openwrt/openwrt.git openwrt.git"
	@echo

status:
	machinectl status $(TAG)
list:
	machinectl list
on:
	machinectl start $(TAG)
down:
	machinectl stop $(TAG)
shell:
	machinectl shell $(TAG)
off:
	machinectl poweroff $(TAG)
backup:
	machinectl clone $(TAG) $(TAG)-backup
restore: backup
	machinectl clone $(TAG)-backup $(TAG)
bootstrap:
	sudo bash bootstrap.sh
# Asus RT-AC68U
# NETGEAR R7000
download:
	sudo machinectl copy-from openwrt-builder /home/builder/openwrt.git/bin/ $(REDIST_DIR)/
	make download_config
download_config:
	sudo machinectl copy-from openwrt-builder /home/builder/openwrt.git/.config $(REDIST_DIR)/config.buildinfo

