
VERSION ?= $(shell cat .version)
TAG ?= $(shell cat .name)

all: help

help:
	@echo -e "$(TAG) v$(VERSION) usage"
	@echo
	@echo "One of the following commands:"
	@echo -e "  on, down, off, list, status, shell, backup, restore"
	@echo
	@echo -e "The $(TAG) systemd container can be setup by using the"
	@echo -e "bootstrap target -- make bootstrap."
	@echo
	@echo -e "Do not forget to install the development packages mentioned in"
	@echo -e "the build system guide at"
	@echo -e "https://openwrt.org/docs/guide-developer/toolchain/nspawn"
	@echo
	@echo -e "The user login is builder and the password is builder. Use su to"
	@echo -e "switch from root to builder or vice versa."
	@echo
	@echo -e "Lastly, you will want to clone the openwrt git repo:"
	@echo -e "git clone https://github.com/openwrt/openwrt.git openwrt.git"
	@echo -e 
	@echo -e "NOTE: All targets here require sudo privileges!"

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

