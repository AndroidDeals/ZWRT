# SPDX-License-Identifier: GPL-2.0-only

include $(TOPDIR)/rules.mk

PKG_NAME:=honk
PKG_VERSION:=2026.12.25~c0c9de7
PKG_RELEASE:=1
PKG_LICENSE:=AGPL-3.0-only
RSTRIP:=:

PKG_SOURCE_VERSION:=c0c9de707d756e182cd6863fdc2f21fea5bc3ed2
PKG_SOURCE:=honk-$(PKG_SOURCE_VERSION).tar.gz
PKG_SOURCE_URL:=https://codeload.github.com/daeuniverse/honk/tar.gz/
PKG_SOURCE_URL_FILE:=$(PKG_SOURCE_VERSION)
PKG_HASH:=89c11182ecb760ed36efa2a84587b47b980025efce943f6f21193bf39a989dab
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
