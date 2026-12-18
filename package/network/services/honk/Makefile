# SPDX-License-Identifier: GPL-2.0-only

include $(TOPDIR)/rules.mk

PKG_NAME:=honk
PKG_VERSION:=2026.12.18~91bf447
PKG_RELEASE:=2
PKG_LICENSE:=AGPL-3.0-only
RSTRIP:=:

PKG_SOURCE_VERSION:=91bf4476095dc05f799c48ccd6c7c7a032d644f1
PKG_SOURCE:=honk-$(PKG_SOURCE_VERSION).tar.gz
PKG_SOURCE_URL:=https://codeload.github.com/daeuniverse/honk/tar.gz/
PKG_SOURCE_URL_FILE:=$(PKG_SOURCE_VERSION)
PKG_HASH:=20c43980e20b8785668a9827b40961db89c5ee4267d3d64c41e84cb8851deb37
PKG_BUILD_DIR:=$(BUILD_DIR)/honk-$(PKG_SOURCE_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/honk
  SECTION:=net
  CATEGORY:=Network
  SUBMENU:=Web Servers/Proxies
  TITLE:=Honk eBPF transparent proxy engine
  URL:=https://github.com/daeuniverse/honk/tree/$(PKG_SOURCE_VERSION)
  DEPENDS:=@aarch64 @KERNEL_DEBUG_INFO_BTF +ca-bundle +kmod-sched-bpf +kmod-veth +kmod-nft-queue +v2ray-geoip +v2ray-geosite
endef

define Build/Compile
	STAGING_DIR="$(STAGING_DIR)" \
		HONK_TARGET_CROSS="$(TARGET_CROSS)" \
		HONK_TOOLCHAIN_DIR="$(TOOLCHAIN_DIR)" \
		HONK_BUILD_VERSION="$(PKG_VERSION)-r$(PKG_RELEASE)" \
		bash $(CURDIR)/build-honk.sh "$(PKG_BUILD_DIR)"
endef

define Package/honk/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/target/aarch64-unknown-linux-musl/release-musl/honk-core $(1)/usr/bin/
endef

$(eval $(call BuildPackage,honk))
