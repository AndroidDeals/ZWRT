include $(TOPDIR)/rules.mk

PKG_NAME:=luci-theme-smartisan
PKG_VERSION:=2.5.3
PKG_RELEASE:=1
PKG_SOURCE_VERSION:=b9f7202cc10e3b35ffdf6df7ab6d70384e330ae8
PKG_SOURCE:=$(PKG_NAME)-$(PKG_SOURCE_VERSION).tar.gz
PKG_SOURCE_URL:=https://codeload.github.com/AndroidDeals/luci-theme-smartisan/tar.gz/
PKG_SOURCE_URL_FILE:=$(PKG_SOURCE_VERSION)
PKG_HASH:=3c3d2b7dab6e988f959084d8ca2aa02f8017ff6c215a80ba8ded8564c9731687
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
	$(INSTALL_DIR) $(1)/www $(1)/usr/share/ucode/luci/template
	$(CP) $(PKG_BUILD_DIR)/root/. $(1)/
	$(CP) $(PKG_BUILD_DIR)/htdocs/. $(1)/www/
	$(CP) $(PKG_BUILD_DIR)/ucode/template/. $(1)/usr/share/ucode/luci/template/
endef

define Package/luci-theme-smartisan/prerm
[ -n "$$IPKG_INSTROOT" ] || [ "$$PKG_UPGRADE" = 1 ] || { \
	/etc/init.d/smartisan-monitor stop >/dev/null 2>&1 || true; \
	rm -f /var/run/smartisan-monitor/history.json /var/run/smartisan-monitor/history.json.new; \
}
exit 0
endef

$(eval $(call BuildPackage,luci-theme-smartisan))
