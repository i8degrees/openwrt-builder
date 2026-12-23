# Makefile:jeff
#
#

IS_ROOTLESS := $(findstring rootless,$(shell docker info -f '{{.SecurityOptions}}' 2>/dev/null))

CPU_CORES 			?= $(($(nproc)))

VERSION 				?= $(shell cat .sw_version)
TAG 						?= $(shell cat .name)
REDIST_DIR 			?= $(shell pwd)/dist

DOCKER_USERID 	?= i8degrees
FW_VERSION 			?= $(shell cat .fw_version)
SW_VERSION 			?= $(shell cat .sw_version)

REPOSITORY 			?= $(shell cat .tag)
RAW_ALPINE_TAG 	?= $(REPOSITORY):alpine-$(FW_VERSION)
ALPINE_TAG 			:= $(shell printf '%s' "$(RAW_ALPINE_TAG)" | tr '+' '_')
RAW_DEBIAN_TAG 	?= $(REPOSITORY):debian-$(FW_VERSION)
DEBIAN_TAG 			:= $(shell printf '%s' "$(RAW_DEBIAN_TAG)" | tr '+' '_')

# Host path to your OpenWrt checkout (override via
# `make HOST_SRC=/path/to/openwrt`)
# HOST_SRC      	?= $(abspath $(CURDIR)/../openwrt-builder.git)

# Bind mounts
HOST_BIN   			:= $(CURDIR)/bin
# Fixed container volume(s)
CCACHE_VOL    	:= openwrt-ccache

ifeq ($(IS_ROOTLESS),rootless)
	HOST_UID := 0
	HOST_GID := 0
	OPENWRT_MAKE_FLAGS := FORCE_UNSAFE_CONFIGURE=1
else
	HOST_UID := $(shell id -u)
	HOST_GID := $(shell id -g)
	OPENWRT_MAKE_FLAGS :=
endif

ifeq ($(ADMIN_PUSH),1)
	EXTRA_DOCKER_OPTS	:= --push
endif

CONFIG_INFO_URL	?= "https://openwrt.479831.xyz/snapshots/targets/bcm53xx/generic/config.buildinfo"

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

.PHONY: build
build:
	make build_alpine
	make build_debian
.PHONY: build_debian
build_debian:
	@echo "INFO: Building $(DOCKER_USERID)/$(DEBIAN_TAG) Docker container..."
	mkdir -pv "$(CURDIR)/bin"
	# !! chown 100000:100000 bin
	# !! (this step should only be done when running Docker as root)
	docker build \
		--tag $(DOCKER_USERID)/$(DEBIAN_TAG) \
		--network=host \
		$(EXTRA_DOCKER_OPTS) \
		--pull \
		--progress=plain \
		--file Dockerfile.debian \
		--build-arg OPENWRT_MAKE_FLAGS=${OPENWRT_MAKE_FLAGS} \
		--build-arg USER_UID=${HOST_UID} \
		--build-arg USER_GID=${HOST_GID} \
		--build-arg CONFIG_INFO_URL=${CONFIG_INFO_URL} \
		--build-arg CPU_CORES=${CPU_CORES} \
		--build-arg FW_VERSION=${FW_VERSION} \
		--build-arg SW_VERSION=${SW_VERSION} \
	.
.PHONY: build_alpine
build_alpine:
	@echo "INFO: Building $(DOCKER_USERID)/$(ALPINE_TAG) Docker container..."
	mkdir -pv "$(CURDIR)/bin"
	# !! chown 100000:100000 bin
	# !! (this step should only be done when running Docker as root)
	docker build \
		--tag $(DOCKER_USERID)/$(ALPINE_TAG) \
		--network=host \
		$(EXTRA_DOCKER_OPTS) \
		--pull \
		--progress=plain \
		--file Dockerfile.alpine \
		--build-arg OPENWRT_MAKE_FLAGS=${OPENWRT_MAKE_FLAGS} \
		--build-arg USER_UID=${HOST_UID} \
		--build-arg USER_GID=${HOST_GID} \
		--build-arg CONFIG_INFO_URL=${CONFIG_INFO_URL} \
		--build-arg CPU_CORES=${CPU_CORES} \
		--build-arg FW_VERSION=${FW_VERSION} \
		--build-arg SW_VERSION=${SW_VERSION} \
	.
# --workdir "/builder/openwrt.git"
# --workdir "/workdir"
.PHONY: test_alpine
test_alpine:
	make generate_sign_keys
	docker run \
		--rm -it --tty \
		--ulimit 'nofile=1024:262144' \
		--volume "$(PWD):/workdir" \
		--volume "$(HOST_BIN):/builder/openwrt.git/bin" \
		--workdir "/builder/openwrt.git" \
		--volume "$(CCACHE_VOL):/builder/ccache" \
		--volume "$(PWD)/keys/private-key.pem:/builder/openwrt.git/private-key.pem:ro" \
		--volume "$(PWD)/keys/public-key.pem:/builder/openwrt.git/public-key.pem:ro" \
	$(DOCKER_USERID)/$(ALPINE_TAG) /bin/bash
.PHONY: test_debian
test_debian:
	make generate_sign_keys
	docker run \
		--rm -it --tty \
		--ulimit 'nofile=1024:262144' \
		--volume "$(PWD):/workdir" \
		--volume "$(HOST_BIN):/builder/openwrt.git/bin" \
		--workdir "/builder/openwrt.git" \
		--volume "$(CCACHE_VOL):/builder/ccache" \
		--volume "$(PWD)/keys/private-key.pem:/builder/openwrt.git/private-key.pem:ro" \
		--volume "$(PWD)/keys/public-key.pem:/builder/openwrt.git/public-key.pem:ro" \
	$(DOCKER_USERID)/$(DEBIAN_TAG) /bin/bash
# !! experimental / broken
.PHONY: build_with_local_ccache
build_with_local_ccache:
	CCACHE_DIR=xxx docker build \
  	--cache-from type=local,src=/mnt/fs1/ccache \
  	--cache-to type=local,dest=${CCACHE_DIR},mode=max \
		--network=host \
		$(EXTRA_DOCKER_OPTS) \
		--file Dockerfile.alpine \
		--build-arg OPENWRT_MAKE_FLAGS=${OPENWRT_MAKE_FLAGS} \
		--build-arg USER_UID=${HOST_UID} \
		--build-arg USER_GID=${HOST_GID} \
		--build-arg CONFIG_INFO_URL=${CONFIG_INFO_URL} \
		--build-arg CPU_CORES=${CPU_CORES} \
		--build-arg FW_VERSION=${FW_VERSION} \
		--build-arg SW_VERSION=${SW_VERSION} \
  	--tag $(REPOSITORY):alpine-$(FW_VERSION) \
	.
# !! experimental (untested on this repo!)
# WARNING! Will automatically push, since multi-platform images are not available locally.
# Use `REPOSITORY` arg to specify which container repository to push the images to.
.PHONY: buildx
buildx:
	#docker run --privileged --rm tonistiigi/binfmt --install linux/amd64
	docker run --rm tonistiigi/binfmt --install linux/amd64
	docker buildx create --name $(REPOSITORY)-builder:$(SW_VERSION) --driver docker-container --bootstrap
	docker buildx use $(DOCKER_USERID)/$(REPOSITORY)-builder:$(SW_VERSION)
	docker buildx build \
		--platform linux/amd64 \
		$(EXTRA_DOCKER_OPTS) \
		--tag $(REPOSITORY):$(SW_VERSION)-amd64 \
		-f Dockerfile
	.
.PHONY: generate_sign_keys
generate_sign_keys:
	$(CURDIR)/scripts/gen-package-key.sh "$(CURDIR)/keys"
	cp -av "$(CURDIR)/keys/public-key.pem" files/etc/apk/keys/public-key.pem
