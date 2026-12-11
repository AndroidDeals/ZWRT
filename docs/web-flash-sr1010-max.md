# 星云 MAX（SR1010）：从双分区经网页转单槽

目标是让中兴 **ZXSLC SR1010（星云 MAX，ZX279133／128 MiB SPI-NAND）** 从原厂双槽布局迁移到 ZWRT 的 `zte_zxslc-sr1010-max` 单槽布局。路线是 **双槽网页入口 → 启动 initramfs → 过渡环境 → 写入 Max Sysupgrade → 验收单槽**。正常路线不需要拆机、接 TTL 或进入 U-Boot。

> [!IMPORTANT]
> **实测进度**：cnjn 已公开记录从原厂网页进入双槽 ImmortalWrt 的方法。本机另有双槽经 SSH 写入实验过渡包、启动过渡环境，以及最终从单槽启动并挂载 `rootfs_data` 的记录。实验过程中曾借助串口处理 rootfs 写入失败。当前 `sr1010-zwrt-cnjn` 分支没有发布配套过渡包，因此下述从双槽 LuCI 到 Max 的全网页流程仍需验证。

## 推荐路线：先用现成双槽包，再从 LuCI 转 Max

1. **原厂网页 → 双槽 ImmortalWrt。** 参考 [cnjn 的恩山帖](https://www.right.com.cn/forum/thread-8486503-1-1.html)。帖子作者测试的是原厂 `V1.0.0.2B5.8000`，升级页为 `http://192.168.5.1/supgrade.html`。上传 [cnjn v1.2.0 发布页](https://github.com/cnjn/immortalwrt/releases/tag/v1.2.0) 的 `sr1010-owrt-r38045-5996412461.bin`，待重启后访问 `192.168.5.1` 登录 LuCI（帖子给出的初始账号为 `root`、空密码）。本机同名包与 GitHub 公布的 SHA-256 一致：`9c09b6677047f8772a3fd044cbfc52bfca2bb1bfaef780fdb2b8b7f4e167b2c5`。此时还是双槽，先完成分区备份。已有兼容的双槽 ImmortalWrt 时跳过此步。
2. **双槽 LuCI → SR1010 Max 内存过渡版。** 单独构建一个精简的 Max initramfs，带 LAN、DHCP、LuCI 和 Max 的原生升级逻辑，再按旧版 `initramfs-factory.bin` 的方式，用 `sr1010-mkfw.py --dummy-rootfs` 封装成双槽升级器可接收的中兴格式，同时检查旧槽的容量限制。cnjn v1.2.0 的[升级脚本](https://github.com/cnjn/immortalwrt/blob/v1.2.0/target/linux/zte/base-files/lib/upgrade/platform.sh) 会调用 `zte-fwslot check` 校验，再用 `zte-fwslot flash` 写入非运行槽。先验证新过渡包能通过该版本的正常 LuCI 校验；不使用强制刷写。
3. **过渡版 LuCI → Max 正式 Sysupgrade。** 确认过渡版从 RAM 运行、LAN 和 LuCI 可用，且 `/proc/mtd` 已按 Max 布局识别 `kernel` 和 `ubi`，再通过 LuCI 上传 Max 正式包，不保留旧配置。复用 `zte-fwslot flash-single` 和 `nand_do_upgrade`；无需让过渡脚本自动从 U 盘读包，也无需再上传一个独立的分区转换镜像。写完后按本文第五节验收。

这条路线把原厂网页的兼容性留给已公开验证的 cnjn 固件。新做的 Max 内存过渡包只需适配双槽 LuCI 和原厂引导。上机验证应先做到「过渡版启动、可登录、正式包校验通过」，再确认实际写入、重启和配置持久化。

## 一、刷前准备

1. 电脑用网线直连路由器 LAN 口，断开路由器 WAN，电脑先用 DHCP。准备稳定供电。每次重启后重新获取地址，以电脑获得的默认网关或该阶段固件说明为准。历史双槽测试机的管理地址是 `192.168.5.1`，不能据此推断每个阶段的地址。
2. 在双槽系统里备份设置，并把原厂／双槽 MTD 备份存到电脑：`bootloader`、`tags`、`usercfg`、`defcfg`、`firmware-slot1`、`firmware-slot2`、`Plugin`。有 SSH 时先用 `cat /proc/mtd` 核对分区；具备 NAND 备份条件时按分区名读取并校验备份。网页设置备份不能替代 MTD 备份。`bootloader`、`tags`、`usercfg`、`defcfg` 在转换时不应被擦写。
3. 准备下面三个角色的固件，核对机型、用途及发布者给出的 SHA-256（macOS 用 `shasum -a 256 文件名`，Linux 用 `sha256sum 文件名`）。有的历史方案用一个 `initramfs-factory.bin` 同时完成网页入口和过渡启动；这种组合只上传一次，按该包说明判断是否已到第三步。

| 角色 | 应使用的文件 | 使用位置 |
| --- | --- | --- |
| 网页入口 | 明确支持当前双槽后台的 SR1010 内存启动入口，通常是带中兴封装的 `*-initramfs-factory.bin` | 原厂网页「本地升级」，或该入口明确支持的双槽 LuCI |
| 过渡包 | 明确支持 SR1010 **双槽转 Max 单槽**，并说明在哪个界面接收、如何写入正式包的转换固件 | 配套入口指定的页面或上传方式 |
| 正式包 | `immortalwrt-zte-zx279133-zte_zxslc-sr1010-max-squashfs-sysupgrade.bin`，或相同目标的发布文件 `zte_zxslc-sr1010-max-r<修订号>-<提交短哈希>.bin` | 已就绪的 Max 过渡环境；转换完成后的单槽 LuCI |

普通 `*-initramfs.itb` 是裸 FIT 内存镜像。把扩展名改成 `.bin` 不会获得中兴网页所需的封装。`sr1010-owrt-r38045-5996412461.bin` 是双槽系统固件，可作为旧双槽环境的参考；刷完它仍是双槽。SG350H 的入口、过渡包和正式包均不适用。

## 二、在双槽网页写入 initramfs 入口

1. 先确认设备仍是双槽：`/proc/mtd` 应有 `firmware-slot1`、`firmware-slot2` 和 `Plugin`。如果已经有 16 MiB `kernel` 和 106 MiB `ubi`，跳过转换，使用[单槽升级说明](ttl-flash-sr1010.md)。
2. 推荐在 cnjn 双槽 LuCI 的「系统 → 备份与升级」选择配套的 **Max 内存过渡包**。只有专门在原厂后台验证过的入口包才适合从原厂网页直接上传。只在网页正常通过校验时继续；如提示格式、机型或版本不匹配，停止，不勾选强制刷写。
3. 等待写槽和重启完成。电脑重新获取地址后，确认进入入口包说明的 initramfs 环境。若仍进入旧双槽系统，先查双槽状态和启动目标；不要因为上传成功就假定内存系统已启动。

## 三、从入口进入 Max 过渡环境

1. 若入口和过渡包分开，按套件说明从内存系统的指定入口提交过渡包，再等待它启动。若 `initramfs-factory.bin` 本身就启动配套 Max 过渡环境，则无需额外上传第二个包。
2. 过渡系统应在 RAM 中运行，以便改写原双槽占用的 NAND 区域。准备写入正式包前，核对它报告的板型与分区：`zte,zx279133-sr1010-max`、`kernel` 16 MiB、`ubi` 106 MiB。如果仍看到 `firmware-slot1/2`，或者配套过渡系统没有可用的接收入口，停在这里。
3. **在 RAM 里看到 Max 分区表，只表示当前内核用 Max 布局识别闪存**。必须在正式包写完并从 NAND 启动后再验收。

## 四、写入 Max Sysupgrade 正式包

1. 如果配套过渡系统明确支持 LuCI 升级，在「系统 → 备份与升级」上传同一套件指定的 Max Sysupgrade 包。**取消保留配置**，通过机型和镜像校验后再确认。如果过渡系统规定用 U 盘或专用入口，以该系统说明为准；不要把正式包交给原厂后台或旧双槽 LuCI。
2. 等待 `kernel` 和 UBI `rootfs` 均写完并由系统重启。开始写入后不要断电或拔 U 盘。若报错，不要把“内核写入成功”当作转换完成；保留过渡日志，尤其要看 `rootfs` 写入是否完成。历史实验脚本在 `cannot write rootfs volume` 处曾失败，这时双槽数据可能已经被擦写，不能假定重启会回到旧系统。
3. 完成后，原 `firmware-slot1`（41 MiB）+ `firmware-slot2`（41 MiB）+ `Plugin`（40 MiB）被合并重划。恢复出厂设置只清空配置，不能恢复双槽布局。

## 五、验收：确认从 NAND 启动且配置可持久化

重启后从 LAN 重新登录 LuCI。可用 SSH 运行以下只读检查：

```sh
cat /tmp/sysinfo/board_name
cat /proc/mtd
ubinfo -a
mount | grep -E ' /rom | /overlay | / '
```

- 板型为 `zte,zx279133-sr1010-max`。
- `/proc/mtd` 有 `01000000`（16 MiB）的 `kernel` 和 `06a00000`（106 MiB）的 `ubi`，不再有 `firmware-slot1`、`firmware-slot2`、`Plugin`。`kernel` 起始于 `0x00600000`，`ubi` 起始于 `0x01600000`。
- `ubinfo -a` 列出 `rootfs` 和 `rootfs_data`；正常启动时 `rootfs_data` 用于 UBIFS `/overlay`。如果用了 U 盘，确认写入完成后取下，再从 LuCI 正常重启一次，确认仍能登录且设置能保留。
- 此后使用 [Max 单槽升级说明](ttl-flash-sr1010.md)。原厂包和双槽包不能再通过 LuCI 或 `sysupgrade` 直接刷回。

## 本机历史镜像与实测边界

| 本机记录 | SHA-256 | 核实情况 |
| --- | --- | --- |
| `ZTEWRT-Beta-1.2.0-immortalwrt-zte-zx279133-zte_zxslc-sr1010-max-initramfs-factory.bin` | `1fc769059c6ca98446bf61c3d7b592f00e79171f24c75528fc474f8eb731dc64` | 已核对是中兴封装；未确认本机记录包含用它从原厂网页成功起步的完整过程。 |
| 自制 `transit-pkg.bin`（保留样本） | `905d82d256daa0b746bef7a1086a1894cf3f34ca386174cf20f2a7a9561f1a07` | 双槽下通过 `zte-fwslot check`，经 SSH 写入另一槽并启动 RAM 环境。没有已验证的网页操作；实验环境曾遇到 U 盘识别和 rootfs 写入失败，不应当作可直接发布的转换包。 |
| `zte_zxslc-sr1010-max-r38450+72-13ac649591.bin` | `b0b7660f954399f6e120b1770260a8b7d745fbf4157312b8f5006557d02d5ae0` | 实机转换时使用的正式包；后续启动日志确认从 `ubi0:rootfs` 启动并挂载 `rootfs_data`。 |

旧版 ZWRT 曾生成 `initramfs-factory.bin`，用来把 Max 内存镜像封装进双槽可识别的格式。上游提交 [`79f58daf`](https://github.com/fxfall/ZWRT/commit/79f58daf0c452b9441e6119b17db29988e74b91b) 移除了该构建产物。当前发布里的裸 `.itb` 和 Max Sysupgrade 包不能单独补齐双槽网页转换流程。
