# SPDX-License-Identifier: GPL-2.0-only
include $(TOPDIR)/rules.mk

PKG_NAME:=zte-fwslot
PKG_RELEASE:=6
PKG_FILE_DEPENDS:=$(CURDIR)/files
PKG_LICENSE:=GPL-2.0-only

include $(INCLUDE_DIR)/package.mk

define Package/zte-fwslot
  SECTION:=utils
  CATEGORY:=Utilities
  TITLE:=ZTE SR1010 Max kernel flasher and status LED
  DEPENDS:=@TARGET_zte +zte-core
endef

define Package/zte-fwslot/description
  Verify and flash the SR1010 Max kernel slot and drive the body status LED.
endef

define Package/zte-fwslot/conffiles
/etc/config/sr1010-netled
endef

define Build/Prepare
endef

define Build/Compile
endef

define Package/zte-fwslot/install
	$(INSTALL_DIR) $(1)/etc/config $(1)/etc/init.d $(1)/etc/uci-defaults $(1)/usr/sbin
	$(LN) zte-core $(1)/usr/sbin/zte-fwslot
	$(INSTALL_CONF) ./files/sr1010-netled.config $(1)/etc/config/sr1010-netled
	$(INSTALL_BIN) ./files/sr1010-netled.init $(1)/etc/init.d/sr1010-netled
	$(INSTALL_BIN) ./files/99-sr1010-netled $(1)/etc/uci-defaults/99-sr1010-netled
	$(INSTALL_BIN) ./files/sr1010-netled $(1)/usr/sbin/sr1010-netled
endef

$(eval $(call BuildPackage,zte-fwslot))
