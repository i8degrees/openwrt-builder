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
	@echo -e "  build_with_local_ccache, buildx, generate_sign_keys"
	@echo
	@echo -e "Begin building or running one of the distribution targets with"
	@echo -e "XXX"
	@echo
	@echo -e "WIP"
	@echo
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
		--build-arg OPENWRT_DEVICE=${OPENWRT_DEVICE} \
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
		--build-arg OPENWRT_DEVICE=${OPENWRT_DEVICE} \
		--build-arg CPU_CORES=${CPU_CORES} \
		--build-arg FW_VERSION=${FW_VERSION} \
		--build-arg SW_VERSION=${SW_VERSION} \
	.
# --workdir "/builder/openwrt.git"
# --workdir "/workdir"
.PHONY: alpine
alpine:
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
.PHONY: debian
debian:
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
