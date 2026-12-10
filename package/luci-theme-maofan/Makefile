include $(TOPDIR)/rules.mk

PKG_NAME:=luci-theme-maofan
PKG_VERSION:=1.2.0
PKG_RELEASE:=2
PKG_SOURCE_VERSION:=938b93a515b83aab98c50393a21174984af80de6
PKG_SOURCE:=$(PKG_NAME)-$(PKG_SOURCE_VERSION).tar.gz
PKG_SOURCE_URL:=https://codeload.github.com/huladabang/luci-theme-maofan/tar.gz/
PKG_SOURCE_URL_FILE:=$(PKG_SOURCE_VERSION)
PKG_HASH:=d4e748f428ebbd0b51ba795a121a2192842b188533c037264007aa1d7913750e
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_SOURCE_VERSION)
PKG_LICENSE:=Apache-2.0
PKG_LICENSE_FILES:=LICENSE NOTICE
PKGARCH:=all

include $(INCLUDE_DIR)/package.mk

MAOFAN_THEME_DIR:=$(PKG_BUILD_DIR)/packages/luci-theme-maofan

define Package/luci-theme-maofan
  SECTION:=luci
  CATEGORY:=LuCI
  SUBMENU:=4. Themes
  TITLE:=MaoFan LuCI theme
  URL:=https://github.com/huladabang/luci-theme-maofan
  DEPENDS:=+luci-base
endef

define Package/luci-app-maofan
  SECTION:=luci
  CATEGORY:=LuCI
  TITLE:=MaoFan dashboard
  DEPENDS:=+luci-base +maofan-data
endef

define Package/maofan-data
  SECTION:=luci
  CATEGORY:=LuCI
  TITLE:=MaoFan dashboard telemetry
  DEPENDS:=+ucode +ucode-mod-fs +ucode-mod-ubus +ucode-mod-uci +ucode-mod-socket +rpcd
endef

define Package/maofan-data/conffiles
/etc/config/maofan
endef

define Build/Compile
endef

define Package/luci-theme-maofan/install
	$(INSTALL_DIR) $(1)/etc/uci-defaults $(1)/www $(1)/usr/share/ucode/luci/template
	$(INSTALL_BIN) $(MAOFAN_THEME_DIR)/root/etc/uci-defaults/30-luci-theme-maofan $(1)/etc/uci-defaults/
	$(CP) $(MAOFAN_THEME_DIR)/htdocs/. $(1)/www/
	$(CP) $(MAOFAN_THEME_DIR)/ucode/template/. $(1)/usr/share/ucode/luci/template/
endef

define Package/luci-app-maofan/install
	$(INSTALL_DIR) $(1)/www
	$(CP) $(PKG_BUILD_DIR)/packages/luci-app-maofan/root/. $(1)/
	$(CP) $(PKG_BUILD_DIR)/packages/luci-app-maofan/htdocs/. $(1)/www/
endef

define Package/maofan-data/install
	$(INSTALL_DIR) $(1)/etc/init.d
	$(CP) $(PKG_BUILD_DIR)/packages/maofan-data/root/. $(1)/
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/packages/maofan-data/root/etc/init.d/maofan-collector $(1)/etc/init.d/
endef

define Package/maofan-data/postinst
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] && exit 0
/etc/init.d/rpcd reload >/dev/null 2>&1 || true
endef

define Package/luci-theme-maofan/postrm
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] && exit 0
[ "$${PKG_UPGRADE}" = 1 ] && exit 0
uci -q delete luci.themes.Maofan
if [ "$$(uci -q get luci.main.mediaurlbase)" = /luci-static/maofan ] && [ -d /www/luci-static/bootstrap ]; then
	uci -q set luci.main.mediaurlbase=/luci-static/bootstrap
fi
uci -q commit luci
endef

$(eval $(call BuildPackage,luci-theme-maofan))
$(eval $(call BuildPackage,luci-app-maofan))
$(eval $(call BuildPackage,maofan-data))
