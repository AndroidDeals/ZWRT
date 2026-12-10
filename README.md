# ZWRT · 星云 MAX（SR1010 Max）

面向中兴星云 MAX（ZTE ZXSLC SR1010 Max）的 ZWRT 定制分支。基于 [fxfall/ZWRT](https://github.com/fxfall/ZWRT) 的 ImmortalWrt 25.12.1 / Linux 7.3.7，使用 `zte/zx279133` 目标与 [`configs/sr1010-zwrt-cnjn.config`](configs/sr1010-zwrt-cnjn.config) 定制包集。

## 固件功能

| 功能 | 星云 MAX 定制镜像 |
| --- | --- |
| 路由与硬件转发 | 普通 PPPoE、fw4 流表卸载和 ZTE NPU 硬件转发；不内置 mwan3、SyncDial 或同步拨号后端。 |
| 网口 | 1× 2.5GbE WAN + 4× 2.5GbE LAN。从 WAN 向右依次为 LAN1、LAN2、LAN3、LAN4。 |
| LuCI | MaoFan 为默认主题，定制镜像包含 MaoFan 仪表盘及数据采集服务；Bootstrap 和 Vantage 可选。 |
| Honk | `honk 2026.12.08~75ce112-r1` 与 `luci-app-daeuniverse 2.0.0-r6`，内核启用 BTF。定制镜像不内置 Prism 或旧 dae 核心。 |
| AP / 光猫管理 | LuCI「网络 → 访问 AP / 光猫」可为物理接口配置管理子网地址，保留原来的 PPPoE 上网方式。 |

该分支保留上游其他机型的目标定义和[刷机文档](docs/README.md)。以下构建配置与验证记录针对 **SR1010 Max**，与双槽版 SR1010 的镜像不通用。

## 镜像与升级

| 文件后缀 | 用途 |
| --- | --- |
| `zte_zxslc-sr1010-max-squashfs-sysupgrade.bin` | 已运行 **SR1010 Max 单槽版 ZWRT** 的设备，通过 LuCI「系统 → 备份与升级」或 `sysupgrade` 升级。 |
| `zte_zxslc-sr1010-max-initramfs.itb` | 按机型文档从引导程序进行内存启动。 |
| `zte_zxslc-sr1010-max.manifest` | 核对镜像内的软件包与版本。 |

刷机前请核对 SHA-256，并参阅 [SR1010 / SR1010 Max 刷机与 TTL 说明](docs/ttl-flash-sr1010.md)。Max 版采用合并后的单槽布局；从原厂或双槽布局切换前，需要按文档备份分区并通过对应流程转换，不能直接上传 Max 的 sysupgrade 镜像。

保留配置升级时，已有 Honk 设置继续沿用。首次启动脚本会清理 Prism / Prism-SB 遗留的 fw4 和 LuCI 服务跟踪注册，保留原有用户配置文件以便手工导出。

## 配置 Honk 和光猫管理

**Honk 首次安装默认关闭。** 在 LuCI 的 daeuniverse 插件中选择 Honk 核心，填入自己的订阅或节点链接，再配置策略组与 DNS 后启用。Honk 配置位于 `/etc/daeuniverse/honk/`。公开源码和镜像不包含私人订阅、节点凭据或面板令牌。

实机已验证 AnyTLS、VLESS 和 Hysteria2 节点可用，以及 AI、Telegram、YouTube、Netflix、GitHub、Microsoft 和 Cloudflare CDN 七组能分别命中规则。这些是实机配置示例，固件不预设服务组或出口。Microsoft 服务与 Windows Update 可以分别走代理和直连；Cloudflare CDN 适合按明确域名匹配，避免按共享 IP 段划分大量其他网站。Netflix 的验证覆盖网页连通和规则命中。

如果 Hysteria2 分享链接包含空的 `pinSHA256=` 并导致当前核心拒绝加载，可移除这个空参数。已有的有效 pin、SNI 和证书校验选项应保留。

要在 PPPoE 拨号时访问桥接光猫（如 `http://192.168.1.1/`），可在「网络 → 访问 AP / 光猫」启用插件，在 **WAN** 管理地址里添加同子网的空闲地址，例如 `192.168.1.254/24`。接在 LAN 下的 AP 则填写 **LAN** 侧地址。若启用了透明代理，把管理地址设为直连，并确保光猫子网不与路由器 LAN 冲突。

## 构建

使用 Debian / Ubuntu Linux，先安装 [OpenWrt 构建依赖](https://openwrt.org/docs/guide-developer/toolchain/install-buildsystem)。

```sh
git clone --branch sr1010-zwrt-cnjn https://github.com/AndroidDeals/ZWRT.git
cd ZWRT
./scripts/feeds update -a
./scripts/feeds install -a
./scripts/feeds uninstall luci-app-syncdial

cat > .config <<'EOF'
CONFIG_TARGET_zte=y
CONFIG_TARGET_zte_zx279133=y
CONFIG_TARGET_zte_zx279133_DEVICE_zte_zxslc-sr1010-max=y
CONFIG_TARGET_ROOTFS_INITRAMFS=y
EOF
cat configs/sr1010-zwrt-cnjn.config >> .config
make defconfig
make -j"$(nproc)" download
make -j"$(nproc)"
```

固件输出位于 `bin/targets/zte/zx279133/`。也可以在 GitHub Actions 手动运行 [Build firmware](https://github.com/AndroidDeals/ZWRT/actions/workflows/build-firmware.yml)，选中本分支和 `zte_zxslc-sr1010-max`，使用上述配置片段。构建成功后可下载 Actions artifacts；勾选发布选项才会生成 [GitHub Release](https://github.com/AndroidDeals/ZWRT/releases)。如需通过 Actions 生成 initramfs，请在传入的配置片段中启用 `CONFIG_TARGET_ROOTFS_INITRAMFS=y`。

## 致谢与许可

- 固件基于 [OpenWrt](https://openwrt.org/)、[ImmortalWrt](https://github.com/immortalwrt/immortalwrt) 和 [fxfall/ZWRT](https://github.com/fxfall/ZWRT)。
- 定制包集参考 [cnjn/immortalwrt](https://github.com/cnjn/immortalwrt)，并集成 [zte-mesh](https://github.com/cnjn/zte-mesh)、[MaoFan](https://github.com/huladabang/luci-theme-maofan)、[Honk](https://github.com/daeuniverse/honk) 与 [LuCI daeuniverse](https://github.com/QiuSimons/luci-app-daeuniverse)。
- 项目许可见 [`COPYING`](COPYING)；各第三方软件包适用各自的许可证。
