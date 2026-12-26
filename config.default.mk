# Default make configuration variables

# just in case you want to change it, do it from your Makefile
USER_CONFIG_DIR ?= .
-include $(USER_CONFIG_DIR)/config.local.mk

# Framework self-reference (relative) directory (should be set in Makefile)
#FRAMEWORK_DIR ?= .

# Default / initial goals (may also be set in Makefile)
DEFAULT_GOAL ?= init
INIT_GOAL ?= $(build-vms)

# Packer base build directory
BUILD_DIR ?= $(HOME)/.cache/packer

# VM architecture
ARCH ?= x86_64

# change default base (optional: only if you use this variable)
#BASE ?= debian
# base OS versions
DEBIAN_VERSION ?= 13
UBUNTU_VERSION ?= 24
# OS installer .iso paths
BASE_ISO_DIR ?= $(HOME)/Downloads/iso
UBUNTU_ISO_NAME ?= ubuntu-$(ver).*-live-server-$(ARCH_ALT).iso
DEBIAN_ISO_NAME ?= debian-$(ver).*-$(ARCH_ALT)-netinst.iso
ARCH_ISO_NAME ?= archlinux-*$(ARCH)*.iso

# VM defaults (for base images)
VM_TIMEZONE ?= Europe/Bucharest
VM_LOCALE ?= en_US
#VM_HOSTNAME ?= ubuntu  # auto: defaults to distro name

# Default user & password
# (passed as args - NOT SECURE! set something temporary in here!)
VM_USER ?= student
VM_PASSWORD ?= student
VM_CRYPTED_PASSWORD ?= $(shell mkpasswd -m sha-512 '$(VM_PASSWORD)')

# Build modifiers
DELETE ?=
FORCE ?= $(DELETE)
DEBUG ?=
PACKER_DEBUG ?=
PAUSE ?= $(DEBUG)

# Extra host->guest port forwards for the QEMU user-mode netdev, comma-separated
# PORT or HOST:GUEST (e.g. '6080,8080:80'); same format as run-qemu.sh EXTRA_FWD
QEMU_EXTRA_FWD ?=

# Packer invocation arguments
PACKER ?= packer
PACKER_ARGS_EXTRA ?=
PACKER_ARGS ?= -on-error=abort $(ARCH_PACKER_ARGS) $(if $(PACKER_DEBUG),-debug) \
			   $(call _packer_var,vm_pause,$(PAUSE)) \
			   $(call _packer_var,vm_debug,$(DEBUG)) \
			   $(call _packer_var,headless,$(HEADLESS_PACKER)) \
			   $(call _packer_var,qemu_monitor,$(QEMU_MONITOR)) \
			   $(call _packer_var,qemu_serial,$(QEMU_SERIAL)) \
			   $(call _packer_var,qemu_ssh_forward,$(SSH_PORT)) \
			   $(call _packer_var,qemu_extra_fwd,$(QEMU_EXTRA_FWD)) \
			   $(call _packer_var,ssh_username,$(VM_USER)) \
			   $(call _packer_var,ssh_password,$(VM_PASSWORD))
PACKER_ARGS += $(PACKER_ARGS_EXTRA)
# see lib/qemu_debug.mk for qemu debugging vars/utils

# ssh goal parameters
SSH ?= ssh
SSH_USER ?= $(VM_USER)
SSH_HOST ?= localhost
SSH_PORT ?= 20022
SSH_ARGS ?= -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null
# Note: this is the default command (you can also override it):
#SSH_COMMAND ?= $(SSH) $(SSH_ARGS) $(SSH_USER)@$(SSH_HOST) -p $(SSH_PORT)

