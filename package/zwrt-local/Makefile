# SPDX-License-Identifier: GPL-2.0-only
#
# fork 本地包：只放"这台设备/这个 fork 专属"的默认值，避免改动上游文件
# （改上游文件会在同步 fxfall/ZWRT 时产生冲突，新增目录不会）。
#
# 安装两条 uci-defaults（首次启动执行一次后自删）：
#   99-zz-zwrt-theme    默认主题设为 Vantage
#   99-zz-zwrt-fwupdate 固件更新源指向本 fork 的 GitHub Releases

include $(TOPDIR)/rules.mk

PKG_NAME:=zwrt-local
PKG_VERSION:=1.0.0
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0-only

include $(INCLUDE_DIR)/package.mk

define Package/zwrt-local
  SECTION:=base
  CATEGORY:=Base system
  TITLE:=ZWRT fork-local defaults (Vantage theme, fwupdate repo)
  PKGARCH:=all
endef

define Package/zwrt-local/description
 Fork-local defaults for this build:
  * select luci-theme-vantage as the default theme, overriding the
    luci-theme-design / luci-theme-bootstrap units that otherwise win
    on first boot;
  * point fwupdate at this fork's releases instead of the
    cnjn/immortalwrt default inherited from upstream.
 Both are plain uci-defaults, so they only seed first-boot defaults and
 never fight the user's later changes.
endef

define Build/Compile
endef

define Package/zwrt-local/install
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./files/99-zz-zwrt-theme $(1)/etc/uci-defaults/99-zz-zwrt-theme
	$(INSTALL_BIN) ./files/99-zz-zwrt-fwupdate $(1)/etc/uci-defaults/99-zz-zwrt-fwupdate
endef

$(eval $(call BuildPackage,zwrt-local))
