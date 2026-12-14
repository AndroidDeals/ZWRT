# ZWRT · 星云 MAX（SR1010 Max）

`sr1010-zwrt-cnjn` 分支**只构建中兴星云 MAX（ZTE ZXSLC SR1010 Max）固件**。基于 [fxfall/ZWRT](https://github.com/fxfall/ZWRT) 的 ImmortalWrt 25.12.1 / Linux 7.3.7，唯一机型为 `zte_zxslc-sr1010-max`。

## 固件功能

| 功能 | 星云 MAX 定制镜像 |
| --- | --- |
| 路由与硬件转发 | 普通 PPPoE、fw4 流表卸载和 ZTE NPU 硬件转发；不内置 mwan3、SyncDial 或同步拨号后端。 |
| 网口 | 1× 2.5GbE WAN + 4× 2.5GbE LAN。从 WAN 向右依次为 LAN1、LAN2、LAN3、LAN4。 |
| LuCI | Smartisan 为默认主题，Bootstrap 可选。 |
| Honk | `honk 2026.12.08~75ce112-r1` 与 `luci-app-daeuniverse 2.0.0-r6`，内核启用 BTF。定制镜像不内置 Prism 或旧 dae 核心。 |
| AP / 光猫管理 | LuCI「网络 → 访问 AP / 光猫」可为物理接口配置管理子网地址，保留原来的 PPPoE 上网方式。 |

## 镜像与升级

| 文件后缀 | 用途 |
| --- | --- |
| `zte_zxslc-sr1010-max-squashfs-sysupgrade.bin` | 已运行 **SR1010 Max 单槽版 ZWRT** 的设备，通过 LuCI「系统 → 备份与升级」或 `sysupgrade` 升级。 |
| `zte_zxslc-sr1010-max-r<版本号>-<提交短哈希>.bin` | Actions 和 GitHub Release 中的同一类 Sysupgrade 镜像；文件名供在线更新识别。 |
| `zte_zxslc-sr1010-max-initramfs.itb` | 用于内存启动与调试的 FIT 镜像。 |
| `zte_zxslc-sr1010-max.manifest` | 核对镜像内的软件包与版本。 |

刷机前请核对 SHA-256，并参阅 [SR1010 Max 升级与 TTL 说明](docs/ttl-flash-sr1010.md)。Max 使用 **16 MiB `kernel` + 106 MiB `ubi`** 的单槽布局。原厂系统或仍使用双槽布局的设备不能直接刷入这里的 Sysupgrade 镜像；首次转换请参阅 [双槽网页转单槽流程](docs/web-flash-sr1010-max.md)，本分支不提供首次转换包。

保留配置升级时，已有 Honk 设置继续沿用。首次启动脚本会清理 Prism / Prism-SB 遗留的 fw4 和 LuCI 服务跟踪注册，保留原有用户配置文件以便手工导出。

## 配置 Honk 和光猫管理

**Honk 首次安装默认关闭。** 在 LuCI 的 daeuniverse 插件中选择 Honk 核心，填入自己的订阅或节点链接，再配置策略组与 DNS 后启用。Honk 配置位于 `/etc/daeuniverse/honk/`。公开源码和镜像不包含私人订阅、节点凭据或面板令牌。

可从 [Honk 节点与分流模板](docs/honk-template/README.md) 开始：订阅直连下载，按地区和服务分组，附带 DNS 和流量规则。

实机已验证 AnyTLS、VLESS 和 Hysteria2 节点可用，以及 AI、Telegram、YouTube、Netflix、GitHub、Microsoft 和 Cloudflare CDN 七组能分别命中规则。这些是实机配置示例，固件不预设服务组或出口。Microsoft 服务与 Windows Update 可以分别走代理和直连；Cloudflare CDN 适合按明确域名匹配，避免按共享 IP 段划分大量其他网站。Netflix 的验证覆盖网页连通和规则命中。

如果 Hysteria2 分享链接包含空的 `pinSHA256=` 并导致当前核心拒绝加载，可移除这个空参数。已有的有效 pin、SNI 和证书校验选项应保留。

要在 PPPoE 拨号时访问桥接光猫（如 `http://192.168.1.1/`），可在「网络 → 访问 AP / 光猫」启用插件，在 **WAN** 管理地址里添加同子网的空闲地址，例如 `192.168.1.254/24`。接在 LAN 下的 AP 则填写 **LAN** 侧地址。若启用了透明代理，把管理地址设为直连，并确保光猫子网不与路由器 LAN 冲突。

## 构建

使用 Debian / Ubuntu Linux，先安装 [OpenWrt 构建依赖](https://openwrt.org/docs/guide-developer/toolchain/install-buildsystem)。
Honk 从固定版本的源码构建，额外需要 [rustup](https://rustup.rs/)、`cmake`、`libclang-dev` 和 `zstd`；构建脚本会安装 Honk 指定的 Rust 工具链。

```sh
git clone --branch sr1010-zwrt-cnjn https://github.com/AndroidDeals/ZWRT.git
cd ZWRT
./scripts/feeds update -a
./scripts/feeds install -a
./scripts/feeds uninstall luci-app-syncdial

cp configs/sr1010-zwrt-cnjn.config .config
make defconfig
make -j"$(nproc)" download
make -j"$(nproc)"
```

固件输出位于 `bin/targets/zte/zx279133/`。也可以在 GitHub Actions 手动运行 [Build firmware](https://github.com/AndroidDeals/ZWRT/actions/workflows/build-firmware.yml)，选择 `sr1010-zwrt-cnjn` 分支即可。工作流使用同一份配置，按触发时的提交构建，产出 Sysupgrade、Initramfs、软件包清单以及构建 SHA、配置、feeds 和 SHA-256 清单。产物可从 Actions 下载；勾选发布选项才会生成 [GitHub Release](https://github.com/AndroidDeals/ZWRT/releases)。使用本仓库更新源时，在线更新只匹配 Max 的升级镜像。

要对比代理核心，先固定测速服务器（记录服务器 ID）、代理节点、协议及 IPv4／IPv6，在同一台有线客户端上按 A→B→A 顺序各跑至少三次。通过代理面板确认**测服连接**命中了同一个出口，再记录下载／上传中位数、路由器每核 CPU 占用与 TCP 重传。另测一组纯直连作为基线。`mux_event_wait` 默认关闭，不作为 Honk 性能调优项。

## 致谢与许可

- 固件基于 [OpenWrt](https://openwrt.org/)、[ImmortalWrt](https://github.com/immortalwrt/immortalwrt) 和 [fxfall/ZWRT](https://github.com/fxfall/ZWRT)。
- 定制包集参考 [cnjn/immortalwrt](https://github.com/cnjn/immortalwrt)，并集成 [zte-mesh](https://github.com/cnjn/zte-mesh)、[Smartisan](https://github.com/AndroidDeals/luci-theme-smartisan)、[Honk](https://github.com/daeuniverse/honk) 与 [LuCI daeuniverse](https://github.com/QiuSimons/luci-app-daeuniverse)。
- 项目许可见 [`COPYING`](COPYING)；各第三方软件包适用各自的许可证。
