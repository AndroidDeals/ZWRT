# ZTE ZXSLC SR1010 Max 升级与 TTL 说明

- **适用布局**：已运行 ZWRT 的 **SR1010 Max 单槽版**（`zte_zxslc-sr1010-max`）。
- **硬件规格**：`ZX279133`（双核 A53）、512 MiB DDR、128 MiB SPI-NAND、1× 2.5G WAN + 4× 2.5G LAN（`RTL8372N`）+ USB

---

## 一、固件产物

| 文件 | 用途 |
| :--- | :--- |
| `immortalwrt-zte-zx279133-zte_zxslc-sr1010-max-initramfs.itb` | 内存启动与调试 |
| `immortalwrt-zte-zx279133-zte_zxslc-sr1010-max-squashfs-sysupgrade.bin` | 已运行 Max 单槽版 ZWRT 的设备升级；Actions／Release 中命名为 `zte_zxslc-sr1010-max-r<修订号>-<提交短哈希>.bin`。 |

---

## 二、在 Max 单槽布局上升级

SR1010 Max 回收合并原厂 `firmware-slot1 + firmware-slot2 + Plugin = 122 MiB`，重划为：
- `kernel`：`16 MiB @ 0x00600000`
- `ubi`：`106 MiB @ 0x01600000`（动态 `ubi0:rootfs` + `ubi0:rootfs_data`）

> [!CAUTION]
> **布局限制**：原厂或双槽系统不能直接刷本分支的 Sysupgrade；本分支不提供首次转换包。Max 也拒绝通过 `sysupgrade` 刷回双槽或原厂升级包。转换前应备份原厂与双槽 MTD 分区。

- 在已运行 SR1010 Max 的系统内，后续升级直接使用 LuCI 上传 `zte_zxslc-sr1010-max-squashfs-sysupgrade.bin` 或执行 `sysupgrade` 即可（由 `zte-fwslot flash-single` + `nand_do_upgrade` 自动完成）。

---

## 三、TTL 串口参数与现状说明

| 项目 | 说明 |
| :--- | :--- |
| **串口参数** | `115200 8N1`，流控 `None`，`3.3V`（禁接 VCC） |
| **板载 UART 焊盘参考（星云 MAX，社区实测 #74）** | 4-pin 排针从上到下依次为 `1. GND` / `2. TX` / `3. RX` / `4. VCC`（禁接 VCC）。注意社区反馈（#74）主板丝印的 `2/3` 脚与常规标法可能相反（`2` 脚接 USB-TTL 的 `TX`、`3` 脚接 USB-TTL 的 `RX` 方可通信）；如上电无回显，请优先对调 `TX`/`RX` 两线。 |
| **原厂 U-Boot 参数** | 静态分析原厂 `mtd0` 备份确认 `baudrate=115200`、`bootdelay=2`、`ethact=eth0`、`console=ttyAMA0,115200n8` |
| **原厂 U-Boot 命令现状** | **待实测确认**。原厂 `mtd0` bootloader 包含 `unlock [addr]` / X-Modem 解锁提示，静态扫描未发现明文 `tftp`/`bootm`/`help` 命令字符串；解锁后的具体 TFTP 救砖命令目前尚未收录实机验证日志。 |

> [!IMPORTANT]
> 本分支没有可照抄的原厂 U-Boot 解锁／TFTP 流程。不要套用其他机型的 SPI-NAND 擦写命令。

---

## 四、防变砖红线（严禁擦除的只读分区）

以下原厂关键分区必须全程保持只读保护，**严禁擦除或覆盖**：

| 分区名 | 起始偏移 | 大小 | 说明 |
| :--- | :--- | :--- | :--- |
| `bootloader` (`mtd0`) | `0x00000000` | `1 MiB` | 原厂引导程序（RO） |
| `tags` (`mtd1`) | `0x00100000` | `1 MiB` | 机身标识/MAC/参数标签（RO） |
| `usercfg` (`mtd2`) | `0x00200000` | `2 MiB` | 原厂用户配置区（RO） |
| `defcfg` (`mtd3`) | `0x00400000` | `2 MiB` | 原厂默认配置区（RO） |
