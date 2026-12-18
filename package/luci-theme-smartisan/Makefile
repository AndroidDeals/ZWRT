include $(TOPDIR)/rules.mk

PKG_NAME:=luci-theme-smartisan
PKG_VERSION:=2.5.4
PKG_RELEASE:=1
PKG_SOURCE_VERSION:=e3b364f19da5631e1c7c0b1c2002aafcda3b7928
PKG_SOURCE:=$(PKG_NAME)-$(PKG_SOURCE_VERSION).tar.gz
PKG_SOURCE_URL:=https://codeload.github.com/AndroidDeals/luci-theme-smartisan/tar.gz/
PKG_SOURCE_URL_FILE:=$(PKG_SOURCE_VERSION)
PKG_HASH:=38956e1cc75a1a6611c4d0da565d802ca3a7d8af72677836fdea8336401b11a0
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
