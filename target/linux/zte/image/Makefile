# SPDX-License-Identifier: GPL-2.0-only
include $(TOPDIR)/rules.mk
include $(INCLUDE_DIR)/image.mk
include $(TOPDIR)/target/linux/zte/sr1010.mk

# Linux 7.3's dtc no longer implements this legacy graph check.
DTC_FLAGS := $(filter-out -Wno-graph_child_address,$(DTC_FLAGS))

KERNEL_LOADADDR := 0x80200000
KERNEL_ENTRY := 0x80200000

define Build/sr1010-kernel-slot
	$(STAGING_DIR_HOST)/bin/python3 \
		$(TOPDIR)/target/linux/zte/mkfw/sr1010-mkfw.py \
		--slot-size $(1) \
		"$@" "$@.new" \
		--openssl "$(SR1010_OPENSSL)" \
		--header "$(SR1010_FIRMWARE_DIR)/sr1010-header.bin" \
		--uboot "$(SR1010_FIRMWARE_DIR)/sr1010-uboot.bin" \
		-v "$(VERSION_DIST) $(VERSION_NUMBER)" -p "ZXSLC SR1010" && \
	mv "$@.new" "$@"
endef

define Device/Default
  PROFILES := Default
  FILESYSTEMS := squashfs
  KERNEL_NAME := Image
  KERNEL = kernel-bin | lzma | fit lzma $$(KDIR)/image-$$(firstword $$(DEVICE_DTS)).dtb
  KERNEL_INITRAMFS = kernel-bin | gzip | fit gzip $$(KDIR)/image-$$(firstword $$(DEVICE_DTS)).dtb
  KERNEL_SUFFIX := .itb
  KERNEL_INITRAMFS_SUFFIX := .itb
  DEVICE_DTS_DIR := $(DTS_DIR)/zte
  IMAGES :=
endef

include sr1010-max.mk

$(eval $(call BuildImage))
