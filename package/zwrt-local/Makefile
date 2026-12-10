# SPDX-License-Identifier: GPL-2.0-only
#
# fork 本地包：只放"这台设备/这个 fork 专属"的默认值，避免改动上游文件
# （改上游文件会在同步 fxfall/ZWRT 时产生冲突，新增目录不会）。
#
# 安装 uci-defaults（首次启动执行一次后自删）：
#   99-zz-zwrt-fwupdate 固件更新源指向本 fork 的 GitHub Releases

include $(TOPDIR)/rules.mk

PKG_NAME:=zwrt-local
PKG_VERSION:=1.0.0
PKG_RELEASE:=2
PKG_LICENSE:=GPL-2.0-only

include $(INCLUDE_DIR)/package.mk

define Package/zwrt-local
  SECTION:=base
  CATEGORY:=Base system
  TITLE:=ZWRT fork-local firmware update defaults
  PKGARCH:=all
endef

define Package/zwrt-local/description
 Points fwupdate at this fork's releases on first boot.
endef

define Build/Compile
endef

define Package/zwrt-local/install
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./files/99-zz-zwrt-fwupdate $(1)/etc/uci-defaults/99-zz-zwrt-fwupdate
endef

$(eval $(call BuildPackage,zwrt-local))
