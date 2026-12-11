# SPDX-License-Identifier: GPL-2.0-only
# ZX279133 clocks, PHYs, XPCS, I2C, BTTL SEC and DSA core are provided by the ZTE target.
#
# Packaging rule:
#   After `make target/linux/compile` and `make package/kernel/linux/{clean,compile}`,
#   ALWAYS run `make package/install` BEFORE `make target/linux/install` (never in parallel).

PKG_CONFIG_DEPENDS += CONFIG_ZTE_NPU_VLAN_OFFLOAD

define KernelPackage/zte-npu
  SUBMENU:=Network Devices
  TITLE:=ZTE ZX279133 NPPT NPU and Ethernet driver
  DEPENDS:=@TARGET_zte +kmod-phylink +kmod-ptp
  KCONFIG:=CONFIG_ZTE_ZX279133_ETH=m
  FILES:=$(LINUX_DIR)/drivers/net/ethernet/zte/npu.ko
  AUTOLOAD:=$(call AutoLoad,30,npu,1)
  MODPARAMS.npu:=vlan_offload=$(if $(CONFIG_ZTE_NPU_VLAN_OFFLOAD),1,0)
endef

define KernelPackage/zte-npu/config
  config ZTE_NPU_VLAN_OFFLOAD
	bool "Enable ZTE ZX279133 NPPT hardware 802.1Q VLAN fastpath offload"
	depends on PACKAGE_kmod-zte-npu
	default y
	help
	  Enable hardware C-tag 802.1Q VLAN ingress/egress fastpath acceleration
	  in the ZX279133 NPPT NPU driver and flowtable offload module.
endef

define KernelPackage/zte-npu/description
 Core ZTE ZX279133 NPPT NPU, XMAC/SMAC, IDM DMA, PPU microcode loader,
 SE ZCAM/ERAM/SMMU0 tables, SSCH scheduler and PLCR hardware rate-limiter driver.
endef

$(eval $(call KernelPackage,zte-npu))

define KernelPackage/leds-zx279133-sr
  SUBMENU:=$(LEDS_MENU)
  TITLE:=ZTE ZX279133 front-panel shift-register LEDs
  DEPENDS:=@TARGET_zte @GPIO_SUPPORT
  KCONFIG:=CONFIG_LEDS_ZX279133_SR=m
  FILES:=$(LINUX_DIR)/drivers/leds/leds-zx279133-sr.ko
  AUTOLOAD:=$(call AutoLoad,45,leds-zx279133-sr,1)
endef

define KernelPackage/leds-zx279133-sr/description
 GPIO-driven serial shift-register LED driver for ZTE ZX279133 boards
 with multi-LED front panels driven over DATA/CLK/LATCH lines.
endef

$(eval $(call KernelPackage,leds-zx279133-sr))

define KernelPackage/zte-fnoffload
  SUBMENU:=Network Devices
  TITLE:=ZTE ZX279133 NPPT flowtable hardware offload
  DEPENDS:=@TARGET_zte +kmod-zte-npu +kmod-nf-flow +kmod-nft-offload \
	+IPV6:kmod-nf-nat6 +kmod-ipip +IPV6:kmod-ip6-tunnel +IPV6:kmod-sit \
	+kmod-gre +IPV6:kmod-gre6 +kmod-vxlan +kmod-wireguard \
	+kmod-ipsec +kmod-ipsec4 +IPV6:kmod-ipsec6 +IPV6:kmod-xfrm-interface \
	+kmod-nft-xfrm
  KCONFIG:=CONFIG_ZTE_ZX279133_FNOFFLOAD=m
  FILES:=$(LINUX_DIR)/drivers/net/ethernet/zte/fnoffload.ko
  AUTOLOAD:=$(call AutoLoad,42,fnoffload)
  MODPARAMS.fnoffload:=vlan_offload=$(if $(CONFIG_ZTE_NPU_VLAN_OFFLOAD),1,0)
endef

define KernelPackage/zte-fnoffload/description
 Netfilter flowtable hardware offload frontend (IPv4/IPv6, VLAN, PPPoE,
 <= /64 NAT66 prefix translation, DSCP wash, and Smart SQM queue/PLCR binding).
endef

$(eval $(call KernelPackage,zte-fnoffload))

define KernelPackage/zte-rtl8372n
  SUBMENU:=Network Devices
  TITLE:=ZTE ZX279133 RTL8372N DSA switch driver
  DEPENDS:=@TARGET_zte +kmod-zte-npu +kmod-dsa
  KCONFIG:= \
	CONFIG_ZTE_ZX279133_LAN_CONDUIT=m \
	CONFIG_ZTE_ZX279133_RTL8372N=m
  FILES:= \
	$(LINUX_DIR)/drivers/net/ethernet/zte/zx279133-lan-conduit.ko \
	$(LINUX_DIR)/drivers/net/ethernet/zte/zx279133-rtl8372n.ko
  AUTOLOAD:=$(call AutoLoad,35,zx279133-lan-conduit zx279133-rtl8372n,1)
endef

define KernelPackage/zte-rtl8372n/description
 DSA switch driver for ZTE ZX279133 routers equipped with a Realtek RTL8372N
 external switch over 10G USXGMII / 10GBase-R (e.g. ZTE SR1010).
endef

$(eval $(call KernelPackage,zte-rtl8372n))

define KernelPackage/npu-tun
  SUBMENU:=$(NETWORK_SUPPORT_MENU)
  TITLE:=NPU-accelerated universal TUN/TAP direct-injection driver
  DEPENDS:=@TARGET_zte +kmod-zte-npu
  PROVIDES:=kmod-tun
  KCONFIG:=CONFIG_TUN
  FILES:=$(LINUX_DIR)/drivers/net/tun.ko
  AUTOLOAD:=$(call AutoLoad,30,tun)
endef

define KernelPackage/npu-tun/description
 NPU-accelerated drop-in replacement for kmod-tun providing zero-sk_buff
 64-frame batched XDP direct-injection (ndo_xdp_xmit), hardware L4 checksum
 offload propagation, and automatic multi-TUN discovery for Mihomo, EasyTier,
 Tailscale, Sing-box, OpenVPN, and standard /dev/net/tun applications.
endef

$(eval $(call KernelPackage,npu-tun))
