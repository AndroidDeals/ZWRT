#
# SPDX-License-Identifier: GPL-2.0-only
#
# Access AP / Modem: reach an AP or an upstream CPE that lives on another
# subnet, without leaking that subnet into the LAN.
#
# Originally by Turing <Turing@xusw.com>, distributed as luci-app-ap-modem.
# This copy reimplements the init script in POSIX sh (the original used
# bash-only [[ ]] and ${x/a/b}, which busybox ash does not provide) so it
# runs on a stock OpenWrt/ImmortalWrt image without pulling in bash.

include $(TOPDIR)/rules.mk

PKG_VERSION:=1.0.4
PKG_RELEASE:=2
PKG_MAINTAINER:=Turing <Turing@xusw.com>
PKG_LICENSE:=GPL-2.0-only

LUCI_TITLE:=Easy Access AP / Modem
LUCI_DESCRIPTION:=Let LAN clients reach an AP or an upstream CPE on a \
	different subnet, through a veth pair instead of an extra br-lan \
	address, so the upstream subnet is never advertised on the LAN.
LUCI_DEPENDS:=+kmod-veth
LUCI_PKGARCH:=all

define Package/luci-app-ap-modem/conffiles
/etc/config/ap_modem
endef

include $(TOPDIR)/feeds/luci/luci.mk

# call BuildPackage - OpenWrt buildroot signature
