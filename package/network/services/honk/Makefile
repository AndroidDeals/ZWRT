# SPDX-License-Identifier: GPL-2.0-only

include $(TOPDIR)/rules.mk

PKG_NAME:=honk
PKG_VERSION:=2026.12.08~75ce112
PKG_RELEASE:=1
PKG_LICENSE:=AGPL-3.0-only
PKG_BUILD_DEPENDS:=apk/host
RSTRIP:=:

# Repackage the upstream static AArch64 binary with this firmware's kmod
# dependencies. Do not install the upstream OpenWrt APK into the image.
PKG_SOURCE:=honk-$(subst ~,.,$(PKG_VERSION))-r1-aarch64_generic-openwrt-25.12.6.apk
PKG_SOURCE_URL:=https://github.com/QiuSimons/luci-app-daeuniverse/releases/download/daeuniverse_2.0.0-r6_honk_2026.12.08_75ce112_dae_2026.12.05_6eb099a
PKG_HASH:=ae2f1d5b2f91e7a8e38e357421ae22e6a1ee201689800b99fc8ba872f84ed8a4
PKG_UNPACK:=:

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
	$(STAGING_DIR_HOST)/bin/apk extract --allow-untrusted --destination $(PKG_BUILD_DIR) $(DL_DIR)/$(PKG_SOURCE)
endef

define Package/honk/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/usr/bin/honk-core $(1)/usr/bin/
endef

$(eval $(call BuildPackage,honk))
