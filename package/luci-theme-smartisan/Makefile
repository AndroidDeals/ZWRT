include $(TOPDIR)/rules.mk

PKG_NAME:=luci-theme-smartisan
PKG_VERSION:=2.0.2
PKG_RELEASE:=1
PKG_SOURCE_VERSION:=6c18d6e06f6071e240baba9c0caeaf61188aa22a
PKG_SOURCE:=$(PKG_NAME)-$(PKG_SOURCE_VERSION).tar.gz
PKG_SOURCE_URL:=https://codeload.github.com/AndroidDeals/luci-theme-smartisan/tar.gz/
PKG_SOURCE_URL_FILE:=$(PKG_SOURCE_VERSION)
PKG_HASH:=10d89761873aa98233aef0bf0846cf0621e697f536fe8ffd5611bc0861c59dcc
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_SOURCE_VERSION)
PKGARCH:=all

include $(INCLUDE_DIR)/package.mk

define Package/luci-theme-smartisan
  SECTION:=luci
  CATEGORY:=LuCI
  SUBMENU:=4. Themes
  TITLE:=Smartisan OS style LuCI theme
  URL:=https://github.com/AndroidDeals/luci-theme-smartisan
  DEPENDS:=+luci-base
endef

define Build/Compile
endef

define Package/luci-theme-smartisan/install
	$(INSTALL_DIR) $(1)/etc/uci-defaults $(1)/www $(1)/usr/share/ucode/luci/template
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/root/etc/uci-defaults/30_luci-theme-smartisan $(1)/etc/uci-defaults/
	$(CP) $(PKG_BUILD_DIR)/htdocs/. $(1)/www/
	$(CP) $(PKG_BUILD_DIR)/ucode/template/. $(1)/usr/share/ucode/luci/template/
endef

$(eval $(call BuildPackage,luci-theme-smartisan))
