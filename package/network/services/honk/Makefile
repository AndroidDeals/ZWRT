# SPDX-License-Identifier: GPL-2.0-only

include $(TOPDIR)/rules.mk

PKG_NAME:=honk
PKG_VERSION:=2026.12.22~c8fe93f
PKG_RELEASE:=3
PKG_LICENSE:=AGPL-3.0-only
RSTRIP:=:

PKG_SOURCE_VERSION:=c8fe93f9bba7957132ce99c69161a501791afd46
PKG_SOURCE:=honk-$(PKG_SOURCE_VERSION).tar.gz
PKG_SOURCE_URL:=https://codeload.github.com/daeuniverse/honk/tar.gz/
PKG_SOURCE_URL_FILE:=$(PKG_SOURCE_VERSION)
PKG_HASH:=5341b0847ac9f3bc8ab28f53efbb51b79955e6e52be84165393f4a2806ff2018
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
