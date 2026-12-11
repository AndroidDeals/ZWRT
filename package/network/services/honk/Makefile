# SPDX-License-Identifier: GPL-2.0-only

include $(TOPDIR)/rules.mk

PKG_NAME:=honk
PKG_VERSION:=2026.12.08~75ce112
PKG_RELEASE:=2
PKG_LICENSE:=AGPL-3.0-only
RSTRIP:=:

PKG_SOURCE_VERSION:=75ce11267ea3fb36bc39439faf73e09da01d33c2
PKG_SOURCE:=honk-$(PKG_SOURCE_VERSION).tar.gz
PKG_SOURCE_URL:=https://codeload.github.com/daeuniverse/honk/tar.gz/
PKG_SOURCE_URL_FILE:=$(PKG_SOURCE_VERSION)
PKG_HASH:=61c2012839eb0fd12f56060c4efc74c6fe6402c3b4e992a0f5b717c54c34308f
PKG_BUILD_DIR:=$(BUILD_DIR)/honk-$(PKG_SOURCE_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/honk
  SECTION:=net
  CATEGORY:=Network
  SUBMENU:=Web Servers/Proxies
  TITLE:=Honk eBPF transparent proxy engine
  URL:=https://github.com/daeuniverse/honk/tree/75ce11267ea3fb36bc39439faf73e09da01d33c2
  DEPENDS:=@aarch64 @KERNEL_DEBUG_INFO_BTF +ca-bundle +kmod-sched-bpf +kmod-veth +kmod-nft-queue +v2ray-geoip +v2ray-geosite
endef

define Build/Compile
	STAGING_DIR="$(STAGING_DIR)" \
		HONK_TARGET_CROSS="$(TARGET_CROSS)" \
		HONK_TOOLCHAIN_DIR="$(TOOLCHAIN_DIR)" \
		bash $(CURDIR)/build-honk.sh "$(PKG_BUILD_DIR)"
endef

define Package/honk/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/target/aarch64-unknown-linux-musl/release-musl/honk-core $(1)/usr/bin/
endef

$(eval $(call BuildPackage,honk))
