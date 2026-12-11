# SPDX-License-Identifier: GPL-2.0-only
#
# Easy Access AP / Modem：让局域网客户端访问「另一个子网」里的 AP 或光猫。
#
# 上游：https://github.com/zyqfork/luci-app-ap-modem（原版 by Turing）
#
# 本 fork 相对上游的改动，都是为了让它在 ImmortalWrt 25.12 这套树上直接可用：
#   * init 脚本重写为 POSIX sh。上游用了 [[ ]] 和 ${x/a/b}，只有 bash 支持，
#     busybox ash 会直接报语法错误；
#   * 子网重叠判定重写。上游用 `ipcalc.sh "$vip" "$PREFIX"` 这种
#     「地址 + 掩码」的两参数形式，却把前缀长度（如 24）当掩码传进去，
#     ipcalc 的 str2ip 会失败，eval 拿到空串，判定结果实际是错的；
#   * 重复执行不再产生变更。上游每次启动都先删后加，即使地址没变也会
#     留下待 commit 的改动，等于每次开机重写一遍 /etc/config/network；
#   * /32 按 /24 处理。上游把 /32 直接丢掉，页面上填了却什么都不发生；
#   * 关闭时彻底删除 vap_lan / vap_wan / veth 段，不留半配置；
#   * po 目录改成 zh_Hans。本仓库 luci.mk 的语言 key 是 zh_Hans / zh_Hant，
#     上游的 po/zh-cn/ 在这里不会被识别，翻译包根本不会生成。
#
# 顺带一提，翻译能生效与 lmo 文件名无关：LuCI 的 load_catalog() 会把
# /usr/lib/lua/luci/i18n 下所有 *.lmo 合并进同一张全局表，按原文哈希查表。

include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-ap-modem
PKG_VERSION:=1.0.4
PKG_RELEASE:=6
PKG_LICENSE:=GPL-2.0-only
PKG_MAINTAINER:=Turing <Turing@xusw.com>

LUCI_TITLE:=Easy Access AP / Modem
LUCI_DESCRIPTION:=Let LAN clients reach an AP or an upstream CPE that lives on \
	a different subnet, through a veth pair instead of an extra br-lan \
	address, so the upstream subnet is never advertised on the LAN.
LUCI_DEPENDS:=+luci-base +kmod-veth
LUCI_PKGARCH:=all

# luci.mk preserves the staged file mode. Install the service as executable
# even when the source tree was exported without executable bits.
define Build/Prepare/luci-app-ap-modem
	$(INSTALL_BIN) ./root/etc/init.d/ap_modem $(PKG_BUILD_DIR)/root/etc/init.d/ap_modem
	$(INSTALL_BIN) ./root/usr/libexec/rpcd/luci.ap_modem $(PKG_BUILD_DIR)/root/usr/libexec/rpcd/luci.ap_modem
endef

define Package/luci-app-ap-modem/conffiles
/etc/config/ap_modem
endef

# default_postinst 已经会为 filelist 里的 init 脚本做 enable + start，
# 开机时 S21 链接由构建期的 default_postinst 建好。在线升级时，
# default_postinst 不会 enable，须迁移旧版留下的 S20 启动链接。
define Package/luci-app-ap-modem/postinst
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] || {
	if [ -L /etc/rc.d/S20ap_modem ] && \
	   [ "$$(readlink /etc/rc.d/S20ap_modem)" = ../init.d/ap_modem ]; then
		/etc/init.d/ap_modem enable || exit 1
		rm -f /etc/rc.d/S20ap_modem
	fi
	rm -f /tmp/luci-indexcache.*
	rm -rf /tmp/luci-modulecache/
	/etc/init.d/rpcd reload >/dev/null 2>&1 || true
}
exit 0
endef

# 卸载时不需要额外的 prerm：include/package-pack.mk 生成的 pre-deinstall
# 会先调用 default_prerm，它对 filelist 里的每个 /etc/init.d/* 执行
# disable + stop，也就是调这个包的 stop_service，把 veth、br-lan 的 ports
# 和 firewall 里的条目一起清掉。apk 升级走的是 pre-upgrade / post-upgrade，
# 不会触发 pre-deinstall，所以升级时配置原样保留。自己再写一遍 prerm 只会
# 让同一段清理执行两次。

include $(TOPDIR)/feeds/luci/luci.mk

# call BuildPackage - OpenWrt buildroot signature
