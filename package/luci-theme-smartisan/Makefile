include $(TOPDIR)/rules.mk

PKG_NAME:=luci-theme-smartisan
PKG_VERSION:=2.5.1
PKG_RELEASE:=1
PKG_SOURCE_VERSION:=c14e738ed6b1cdab8c8dd6c644a26dd112bb8635
PKG_SOURCE:=$(PKG_NAME)-$(PKG_SOURCE_VERSION).tar.gz
PKG_SOURCE_URL:=https://codeload.github.com/AndroidDeals/luci-theme-smartisan/tar.gz/
PKG_SOURCE_URL_FILE:=$(PKG_SOURCE_VERSION)
PKG_HASH:=bbcb2a079a421058bf5116863cccf3e937b457844ff43d48beac9efb9c56f618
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
