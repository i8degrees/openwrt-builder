# Makefile:jeff
#
#

IS_ROOTLESS := $(findstring rootless,$(shell docker info -f '{{.SecurityOptions}}' 2>/dev/null))

CPU_CORES 				?= $(($(nproc)))

OPENWRT_DEVICE		?= bcm53xx
# OPENWRT_DEVICE	?= ac68u
# OPENWRT_DEVICE	?= r7000
DOCKER_USERID 		?= i8degrees
FW_VERSION 				?= $(shell cat .fw_version)
SW_VERSION 				?= $(shell cat .sw_version)

REPOSITORY 				?= $(shell cat .tag)
RAW_ALPINE_TAG 		?= $(REPOSITORY):alpine-$(FW_VERSION)
ALPINE_TAG 				:= $(shell printf '%s' "$(RAW_ALPINE_TAG)" | tr '+' '_')
RAW_DEBIAN_TAG 		?= $(REPOSITORY):debian-$(FW_VERSION)
DEBIAN_TAG 				:= $(shell printf '%s' "$(RAW_DEBIAN_TAG)" | tr '+' '_')

# Whether or not to use ccache; this speeds up incremental builds
# dramatically, especially when needing to start over. There is a risk of XXX
#
# (This option is not yet implemented; it is always used)
USE_CCACHE				?= 1

# Host path to your OpenWrt checkout (override via
# `make HOST_SRC=/path/to/openwrt`)
# HOST_SRC      	?= $(abspath $(CURDIR)/../openwrt-builder.git)

# Bind mounts
HOST_BIN   				:= $(CURDIR)/bin
BUILD_LOG_VOL			:= $(CURDIR)/build.log
DOWNLOAD_LOG_VOL	:= $(CURDIR)/download.log
DOWNLOAD_VOL			:= $(CURDIR)/dl

# Fixed container volume(s)
CCACHE_VOL    		:= openwrt-ccache

ifeq ($(IS_ROOTLESS),rootless)
	HOST_UID := 0
	HOST_GID := 0
	OPENWRT_MAKE_FLAGS := FORCE_UNSAFE_CONFIGURE=1
else
	HOST_UID := $(shell id -u)
	HOST_GID := $(shell id -g)
	OPENWRT_MAKE_FLAGS :=
endif

ifeq ($(DOCKER_ADMIN),1)
	EXTRA_DOCKER_OPTS	:= --push
endif

all: help

.PHONY: help
help:
	@echo -e "$(DOCKER_USERID)/$(REPOSITORY):$(FW_VERSION) v$(SW_VERSION) usage"
	@echo
	@echo -e "This project is inspired by and thanks to the openwrt build guide"
	@echo -e "at xxx"
	@echo
	@echo -e "One of the following targets:"
	@echo -e "  build, build_debian, build_alpine, debian, alpine"
	@echo -e "  build_with_local_ccache, buildx, generate_sign_keys, push"
	@echo -e "  backup_ccache_volume, restore_ccache_volume"
	@echo
	@echo -e "Begin building or running one of the distribution targets with"
	@echo
	@echo -e "CPU_CORES=xxx OPENWRT_DEVICE=r7000 make build_alpine
	@echo -e "CPU_CORES=xxx OPENWRT_DEVICE=ac68u make build_alpine
	@echo -e "CPU_CORES=xxx OPENWRT_DEVICE=bcm53xx make build_alpine
	@echo
	@echo -e "When moving from one Docker instance to another, i.e.: rootless"
	@echo -e "to root Docker, you may backup and restore the $(CCACHE_VOL)"
	@echo -e "in order to not have to start the build from square one."
	@echo
	@echo -e "make backup_ccache_volume"
	@echo
	@echo -e "WARNING: Stop all build containers made by this project before"
	@echo -e "attempting to make a backup, or else!"
	@echo
	@echo -e "The backup will be put in $(CURDIR)/tmp"
	@echo
	@echo -e "make restore_ccache_volume"
	@echo
	@echo -e "The backup in $(CURDIR)/tmp/<backup>.tar.gz will be restored"
	@echo
.PHONY: build
build:
	make build_alpine
	make build_debian
.PHONY: build_debian
build_debian:
	@echo "INFO: Building $(DOCKER_USERID)/$(DEBIAN_TAG) Docker container..."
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
		--build-arg OPENWRT_DEVICE=${OPENWRT_DEVICE} \
		--build-arg CPU_CORES=${CPU_CORES} \
		--build-arg FW_VERSION=${FW_VERSION} \
		--build-arg SW_VERSION=${SW_VERSION} \
	.
.PHONY: build_alpine
build_alpine:
	@echo "INFO: Building $(DOCKER_USERID)/$(ALPINE_TAG) Docker container..."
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
		--build-arg OPENWRT_DEVICE=${OPENWRT_DEVICE} \
		--build-arg CPU_CORES=${CPU_CORES} \
		--build-arg FW_VERSION=${FW_VERSION} \
		--build-arg SW_VERSION=${SW_VERSION} \
	.
.PHONY: alpine
alpine:
	# !! chown 100000:100000 bin
	# !! (this step should only be done when running Docker as root)
	mkdir -pv "$(CURDIR)/bin"
	mkdir -pv "$(CURDIR)/dl"
	touch "$(CURDIR)/build.log"
	touch "$(CURDIR)/download.log"
	make generate_sign_keys
	docker run \
		--rm -it --tty \
		--ulimit 'nofile=1024:262144' \
		--volume "$(PWD):/workdir" \
		--volume "$(HOST_BIN):/builder/openwrt.git/bin" \
		--workdir "/builder/openwrt.git" \
		--volume "$(DOWNLOAD_VOL):/builder/openwrt.git/dl" \
		--volume "$(CCACHE_VOL):/builder/ccache" \
		--volume "$(BUILD_LOG_VOL):/builder/openwrt.git/build.log" \
		--volume "$(DOWNLOAD_LOG_VOL):/builder/openwrt.git/download.log" \
		--volume "$(PWD)/keys/private-key.pem:/builder/openwrt.git/private-key.pem:ro" \
		--volume "$(PWD)/keys/public-key.pem:/builder/openwrt.git/public-key.pem:ro" \
	$(DOCKER_USERID)/$(ALPINE_TAG) \
	/bin/sh -c "/scripts/build.sh download \
		&& /scripts/build.sh world \
		&& /scripts/build.sh sign \
		&& ccache -s"
.PHONY: debian
debian:
	# !! chown 100000:100000 bin
	# !! (this step should only be done when running Docker as root)
	mkdir -pv "$(CURDIR)/bin"
	mkdir -pv "$(CURDIR)/dl"
	touch "$(CURDIR)/build.log"
	touch "$(CURDIR)/download.log"
	make generate_sign_keys
	docker run \
		--rm -it --tty \
		--ulimit 'nofile=1024:262144' \
		--volume "$(PWD):/workdir" \
		--volume "$(HOST_BIN):/builder/openwrt.git/bin" \
		--workdir "/builder/openwrt.git" \
		--volume "$(DOWNLOAD_VOL):/builder/openwrt.git/dl" \
		--volume "$(CCACHE_VOL):/builder/ccache" \
		--volume "$(BUILD_LOG_VOL):/builder/openwrt.git/build.log" \
		--volume "$(DOWNLOAD_LOG_VOL):/builder/openwrt.git/download.log" \
		--volume "$(PWD)/keys/private-key.pem:/builder/openwrt.git/private-key.pem:ro" \
		--volume "$(PWD)/keys/public-key.pem:/builder/openwrt.git/public-key.pem:ro" \
	$(DOCKER_USERID)/$(DEBIAN_TAG) \
	/bin/sh -c "/scripts/build.sh download \
		&& /scripts/build.sh world \
		&& /scripts/build.sh sign \
		&& ccache -s"
# !! experimental / broken
.PHONY: build_with_local_ccache
build_with_local_ccache:
	CCACHE_DIR=xxx docker buildx build \
  	--cache-from type=local,src=/mnt/fs1/ccache \
  	--cache-to type=local,dest=${CCACHE_DIR},mode=max \
		--network=host \
		$(EXTRA_DOCKER_OPTS) \
		--file Dockerfile.alpine \
		--build-arg OPENWRT_MAKE_FLAGS=${OPENWRT_MAKE_FLAGS} \
		--build-arg USER_UID=${HOST_UID} \
		--build-arg USER_GID=${HOST_GID} \
		--build-arg OPENWRT_DEVICE=${OPENWRT_DEVICE} \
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
	docker buildx rm -f $(REPOSITORY)-builder
	docker buildx create --name $(REPOSITORY)-builder --driver docker-container --bootstrap
	docker buildx use $(REPOSITORY)-builder
	docker buildx build \
		--platform linux/amd64 \
		--load \
		--build-arg OPENWRT_MAKE_FLAGS=${OPENWRT_MAKE_FLAGS} \
		--build-arg USER_UID=${HOST_UID} \
		--build-arg USER_GID=${HOST_GID} \
		--build-arg OPENWRT_DEVICE=${OPENWRT_DEVICE} \
		--build-arg CPU_CORES=${CPU_CORES} \
		--build-arg FW_VERSION=${FW_VERSION} \
		--build-arg SW_VERSION=${SW_VERSION} \
		--tag $(REPOSITORY)-alpine-builder:$(SW_VERSION)
		--file Dockerfile.alpine \
	.
# This target will generate new signing keys *if* existing ones are not found.
# The keys will be bind-mounted upon running one of the container targets,
# alpine or debian.
.PHONY: generate_sign_keys
generate_sign_keys:
	$(CURDIR)/scripts/gen-package-key.sh "$(CURDIR)/keys"
	cp -av "$(CURDIR)/keys/public-key.pem" files/etc/apk/keys/public-key.pem
.PHONY: push
push:
	@echo "Building both Debian && Alpine Linux Docker containers..."
	@echo
	DOCKER_ADMIN=1 make build || exit -1
	@echo "The docker containers are now live at the registry you have setup."
	@echo

# !! We should not rely on the datestamp necessarily being the same as what was
# !! backed up as we cannot be sure that the restore is executed on the same
# !! day as the backup.
# ?? We should consider stopping any build containers that are actively running
# ?? because we risk making an incomplete backup, or worse (file corruption!)
# ?? otherwise. Perhaps we could check for the existence of a lock file here?
.PHONY: backup_ccache_volume
backup_ccache_volume:
	docker run \
		--rm -it --tty \
		--ulimit 'nofile=1024:262144' \
		--volume "$(CCACHE_VOL)":/source:ro \
		--volume "$(CURDIR)/tmp":/backup:rw \
		$(DOCKER_USERID)/$(ALPINE_TAG) \
	/bin/sh -c "tar czf /backup/$(CCACHE_VOL)-$(shell date +%Y%m%d).tar.gz -C /source"

# !! We should not rely on the datestamp necessarily being the same as what was
# !! backed up as we cannot be sure that the restore is executed on the same
# !! day as the backup.
# ?? We should consider stopping any build containers that are actively running
# ?? because we risk making an incomplete backup, or worse (file corruption!)
# ?? otherwise. Perhaps we could check for the existence of a lock file here?
.PHONY: restore_ccache_volume
restore_ccache_volume:
	docker run \
		--rm -it --tty \
		--ulimit 'nofile=1024:262144' \
  	--volume "$(CCACHE_VOL)":/target \
  	--volume "$(CURDIR)/tmp":/backup:ro \
  	$(DOCKER_USERID)/$(ALPINE_TAG) \
	/bin/sh -c "tar xzf /backup/$(CCACHE_VOL)-$(shell date +%Y%m%d).tar.gz -C /target"
