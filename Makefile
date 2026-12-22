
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
	@echo -e "One of the following targets:"
	@echo -e "  on, down, off, list, status, shell, backup, restore, download"
	@echo
	@echo -e "NOTE: All targets here require sudo privileges!"
	@echo
	@echo -e "The $(TAG) systemd container can be setup by using the"
	@echo -e "bootstrap target -- make bootstrap."
	@echo
	@echo -e "The user login is builder. Use `su - builder` to operate under"
	@echo -e "  this user. Never build as root!"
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
copy_ccache:
	sudo machinectl copy-from $(TAG) /home/builder/.cache/ccache/ $(REDIST_DIR)/ccache --force
download:
	sudo machinectl copy-from $(TAG) /home/builder/openwrt.git/bin/ $(REDIST_DIR)/ --force
	#make download_config
	make copy_sign_key
	make copy_gro_script
	make copy_builder_scripts
	make copy_files
	make fix_perms
download_config:
	sudo machinectl copy-from $(TAG) /home/builder/openwrt.git/.config $(REDIST_DIR)/config.buildinfo --force
copy_sign_key:
	sudo machinectl copy-from $(TAG) /home/builder/openwrt-keys/public-key.pem $(REDIST_DIR)/public-key.pem --force
copy_gro_script:
	mkdir -p $(REDIST_DIR)/scripts
	sudo machinectl copy-from $(TAG) /home/builder/Broadcom.git/bcm53xx-performance-kit/gro-off.sh $(REDIST_DIR)/scripts/gro-off.sh --force
copy_builder_scripts:
	sudo machinectl copy-from $(TAG) /home/builder/scripts/ $(REDIST_DIR)/scripts --force
copy_files:
	mkdir -p $(REDIST_DIR)/files
	sudo machinectl copy-from $(TAG) /home/builder/openwrt.git/files/ $(REDIST_DIR)/files --force
fix_perms:
	sudo chown jeff:staff -R dist/

	sudo machinectl copy-from openwrt-builder /home/builder/openwrt.git/.config $(REDIST_DIR)/config.buildinfo

