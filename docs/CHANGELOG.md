# 变更记录

## 2027-01-01（续）— 四份 EFI 同步 2027-01-01 新 Wi‑Fi / 蓝牙驱动；WPA3 与 AirDrop 实测入库说明

- **范围：四份 EFI 均换用 2027-01-01 Community Debug Wi‑Fi + BlueToolFixup 2.9.0 Release（按系统区分，不可交叉）**：
  - Sequoia（`EFI-Sequoia-78WW`、`EFI-Sequoia-83WW`）：`AirportItlwm.kext` 2.4.0 Community Debug **`_20270101-b3ae4406c`**，27,997,472 B，SHA‑256 `cee6208f298d0cf9b801927ea17a202e532ff99238c58fa4fca876368b02b6a6`；`Darwin 24.4.0–24.99.99`、`x86_64`。
  - Tahoe（`EFI-Tahoe-78WW`、`EFI-Tahoe-83WW`）：`AirportItlwm.kext` 2.4.0 Community Debug **`_20270101-100ccfd1b`**，28,076,392 B，SHA‑256 `a3c346c84155ed2f63a6516ce67c25f2ed63da2f376f1c1353dec87bb754e6b5`；`Darwin 25.4.0–25.99.99`、`x86_64`；即 2027-01-01 测试机所用构建（UUID `775E9D2D-C42A-35EE-A4D1-3FBB244277BB`）。
  - 四份 `BlueToolFixup.kext` → **2.9.0 Release**（`as.acidanthera.BlueToolFixup`，`9517a0b4a4d7e647140c8b0f03b4f286efc142b642a11973be603f3f431867a8`，115,848 B）；需先加载 Lilu，`IntelBluetoothFirmware` 2.5.1 保持启用、`IntelBTPatcher` 保持禁用。
  - 配置仅更新驱动注释；`MinKernel/MaxKernel`、`Arch`、Enabled、boot-args 均未变（四份仍默认 `-itlawdl -itlawdlcoex`、`-btlfxa2dpcheck`）。
- **测试结果（仅 Tahoe‑83WW 实机，macOS 26.7.3 25G342，BE200，2027-01-01 构建）**：
  - WPA3 连接问题修复：已连上 5 GHz 信道 149 的 WPA2/WPA3 Personal 混合网络；系统网络类型无法确认是否协商 SAE，纯 WPA3 尚未单独复测。
  - iPhone → Mac AirDrop 两次成功，`-itlawdl -itlawdlcoex` 且保持 Wi‑Fi 连接：20.69 MB → **15.83 MB/s**（126.63 Mbps，约 1.31 秒）；445.21 MB → **65.15 MB/s**（521.18 Mbps，约 6.83 秒）。均走 `awdl0`，`AWDLCoexMode=1`，虚拟 BSS_STA（type=5）激活，channel/homechannel 149。
  - 单次结果、文件大小不同，不代表稳定速度；78WW 两份与 Sequoia 两份的新驱动/结果仍待实机验证。
- 驱动特性（作者说明）：已关联 5 GHz 160 MHz 路由器时允许共享 vSTA 160 MHz AWDL（36–64 / 100–128 信道）；新增 TLC 160 MHz 宽度与 SGI160 安全防线、5 GHz 160 MHz opclass 129 出站通告；Sequoia 版另含同信道 40 队深稳定基线、IWM PR #222 四项提速、国家码/监管区域统一等。
- `tools/check-release.py`：`WIFI_BUILD` 按系统更新为 `("Sequoia", *): _20270101-b3ae4406c`、`("Tahoe", *): _20270101-100ccfd1b`；四份继续要求 `-itlawdl` 与 `-itlawdlcoex`。
- 文档：先同步远程 `4c775a8`（AirDrop/WPA3 实测更新），再同步修改 `README.md`、`README.zh-CN.md`、`README-macOS26-Tahoe.md`（驱动表/实测段/构建对照：测试构建现已随仓库 Tahoe 两份提供）、`EFI-Sequoia-83WW/README.md`、`docs/EFI-DETAILS.md`、`docs/TROUBLESHOOTING.md`、本文件；`SHA256SUMS.txt` 重算。测试 EFI（`EFI-83WW-test` 两份）与仓库 83WW 两份逐文件一致。

## 2027-01-01 — 83WW Tahoe 无线网络复测（仅文档）

测试机更换 AirportItlwm 构建后，WPA3 连接问题已修复。两次隔空投送接收速度为 15.83 MB/s 和 65.15 MB/s。详见[测试条件与构建对照](../README-macOS26-Tahoe.md#airdrop-83ww)。本次未替换仓库驱动。

## 2026-12-30（再续）— 78WW 两份同步新 AWDL Debug Wi-Fi、BlueToolFixup 2.9.0 与 `-itlawdlcoex`

- **范围：`EFI-Sequoia-78WW` 与 `EFI-Tahoe-78WW`（与 83WW 两份对齐；78WW 硬件尚无本轮实机测试记录）**：
  - `AirportItlwm.kext` → **2.4.0 AWDL Debug `_20261230-36fda8572`**：Sequoia 用 15.4–15.x 包（27,657,480 B，`82be5921…`，Darwin `24.4.0–24.99.99`）；Tahoe 用 26.4–26.x 包（27,726,280 B，`6116356d…`，`25.4.0–25.99.99`）；仍不可交叉。
  - `BlueToolFixup.kext` → **Eric 2.9.0 Debug**（`e533f38b…`，150,144 B）；Sequoia 78WW `MinKernel 19.0.0`，Tahoe 78WW `MinKernel 21.0.0`；`Lilu` 先加载、`IntelBluetoothFirmware` 2.5.1 启用、`IntelBTPatcher` 禁用。
  - `boot-args`：78WW 两份追加 **`-itlawdlcoex`**（与已有 `-itlawdl` 同时）。
  - 78WW 的 ACPI（预打补丁 `DSDT.aml`、不替换 MADT）、USB 映射（24 口、`XhciPortLimit=true`）、CPU 栈、Tahoe 的 `NMTrust`/NullMoth 参数等均未改。
- 现状：**四份 EFI 全部使用 2026-12-30 新 AWDL Debug Wi-Fi + BlueToolFixup 2.9.0 Debug，并默认启用 `-itlawdl -itlawdlcoex`**；Sequoia 两份为 15 构建、Tahoe 两份为 26 构建。实测记录仍仅来自 Tahoe‑83WW（2026-12-30 AirDrop 5 次）；其余三份待实机验证。
- `tools/check-release.py`：四份 Wi‑Fi 构建均要求 `_20261230-36fda8572`；`-itlawdlcoex` 改为四份都必须存在。
- 文档：`README.md`、`README.zh-CN.md`、`README-macOS26-Tahoe.md`、`docs/EFI-DETAILS.md`、`docs/TROUBLESHOOTING.md`、本文件；`SHA256SUMS.txt` 重算。

## 2026-12-30（续）— 83WW 两份换用新 AWDL Debug Wi-Fi + BlueToolFixup 2.9.0，默认启用 `-itlawdlcoex`

- **范围：`EFI-Sequoia-83WW` 与 `EFI-Tahoe-83WW`（测试 EFI 与仓库逐文件同步；78WW 两份未动）**：
  - `AirportItlwm.kext` → **2.4.0 AWDL Debug，构建 `_20261230-36fda8572`**：Sequoia 用 15.4–15.x 包（27,657,480 B，`82be5921…`，Darwin `24.4.0–24.99.99`）；Tahoe 用 26.4–26.x 包（27,726,280 B，`6116356d…`，`25.4.0–25.99.99`）；两份构建不能交叉使用。驱动改动：改善首次发现、附近多设备切换、队列回收与同地址漫游；IWM 9000 MQ / AX Legacy 聚合上限、IWM 主数据站点轮换、IWN PAN（主网需在信道 6）；跨信道可能暂时影响主网，各型号吞吐/睡眠唤醒待实测。
  - `BlueToolFixup.kext` → **Eric 2.9.0 Debug**（`as.acidanthera.BlueToolFixup`，`e533f38b…`，150,144 B，构建 `36fda8572`）；需先加载 Lilu；保留 `IntelBluetoothFirmware` 2.5.1 启用、`IntelBTPatcher` 禁用。78WW 两份仍为旧版（Sequoia 2.7.3 / Tahoe 2.8.1 Debug）。
  - `boot-args`：83WW 两份追加 **`-itlawdlcoex`**（与已有 `-itlawdl` 同时；Sequoia 的 `config.plist` 与 `config-with-driver.plist` 都加）。78WW 两份仅 `-itlawdl`，未启用 coex。
  - 其余保持：83WW 的 604 字节原厂 APIC + BAT0/AWAC/RHUB 修复、14 口 USB + `XhciPortLimit=false`；Tahoe 两台（83WW/78WW）的 NMTrust/NullMoth 1401 前置项；没有其它 ACPI/kext/Quirks 变化。
- **测试结果（2026-12-30，83WW + Tahoe 26.7.3 25G342，BE200，AirportItlwm 2.4.0 AWDL Debug + BlueToolFixup 2.9.0；iPhone → Mac 5 次全部成功）**：
  - 20:00:03 OPPO 热点 2.4 GHz 信道 1，`-itlawdl`，17.33 MB，1.80 MB/s，约 9.65 秒；
  - 20:08:07 OPPO 热点 5 GHz 信道 157，`-itlawdl`，17.33 MB，2.18 MB/s，约 7.96 秒；
  - 20:19:57 OPPO 热点 5 GHz 信道 157，`-itlawdl -itlawdlcoex`，49.65 MB，6.29 MB/s，约 7.90 秒；
  - 20:25:26 自动连接 5 GHz 信道 36，`-itlawdl -itlawdlcoex`，50M 档，9.15 MB/s（未估算用时）；
  - 20:26:47 Wi-Fi 开启但未关联任何网络，`-itlawdl -itlawdlcoex`，49.65 MB，**18.52 MB/s（148.14 Mbps）**，约 2.68 秒。
  - 说明：重启后确认 `AWDLCoexMode=1`；速度为 `sharingd` 的 `AirDrop.TransferResult.bytesPerSec`，十进制 MB；每组仅一次、文件大小/AP 不全相同，不能单独量化断开热点或开启参数的贡献；Wi-Fi 与 AWDL 共享无线资源，`-itlawdlcoex` 长时间传输可能导致 Wi-Fi 断开；仅确认 iPhone → Mac 方向。
- `tools/check-release.py`：Wi-Fi 构建校验按 profile 区分（83WW 两份要求 `_20261230-36fda8572`，78WW 保留旧构建）；新增 boot-args 校验（四份须有 `-itlawdl`，仅 83WW 两份须有 `-itlawdlcoex`）。
- 文档：`README.md`、`README.zh-CN.md`、`README-macOS26-Tahoe.md`（驱动表/参数表/实测段/限制）、`EFI-Sequoia-83WW/README.md`、`docs/EFI-DETAILS.md`、`docs/TROUBLESHOOTING.md`、本文件；`SHA256SUMS.txt` 重算。

## 首次安装默认允许固件显示

- 两份 Tahoe 默认关闭 IONDRVSupport 屏蔽规则。两份 Sequoia 默认已允许加载，保留现有显卡驱动备用配置。更新发布检查和初装说明。

## 2026-12-27（续）— Sequoia 83WW 同步 14 口 USB 映射并关闭 XhciPortLimit

- `EFI-Sequoia-83WW`：`UTBMap.kext` 改为与 `EFI-Tahoe-83WW` 相同（XHCI / XHC2 各 14 项，TXHC 5 项，`port-count` 21 / 21 / 5）；`config.plist` 与 `config-with-driver.plist` 的 `Kernel > Quirks > XhciPortLimit` 由 `true` 改为 `false`。其余不变（ACPI 已一致；kext 集合与驱动版本不变）。
- 依据：USB 拓扑取决于 83WW 硬件/BIOS，与 macOS 版本无关；同一映射已在 Tahoe 26.7.3 实机验证。Sequoia 15 已同步配置并通过静态校验，尚未实机启动验证。
- `tools/check-release.py`：USB 精简校验从“仅 Tahoe 83WW”扩为“两份 83WW”（期望 XHCI/XHC2 各 14 口、`XhciPortLimit=false`）；78WW 仍为 24 口 + `true`。
- 文档：`README.md`、`README.zh-CN.md`、`docs/EFI-DETAILS.md`、`docs/BIOS-VERSIONS.md`（usb14 / apic604）、`EFI-Sequoia-83WW/README.md`。
- 现状：四份配置中 83WW 两份均为 14 口 + `XhciPortLimit=false`；78WW 两份仍为 24 口 + `XhciPortLimit=true`。

## 2026-12-27 · 83WW 共用原厂 604 字节 APIC 配置

- 在现有 Sequoia 和 Tahoe 83WW 目录中同步 BAT0、AWAC 和 RHUB，保留各自的驱动与 USB 设置。Sequoia 待实机验证。78WW 未修改。
- 移除独立覆盖配置和生成工具，改用[原表检查](BIOS-VERSIONS.md#apic604)。

## 2026-12-27 · Sequoia 83WW 显卡驱动备用配置

- 修复备用配置引用已移除的 BE200 路径，和默认配置只保留 IONDRVSupport 排除规则的差异。
- 发布检查增加 Wi-Fi 构建标识、备用配置一致性和 78WW 误用 83WW 补丁的检查。未替换任何 kext 或 78WW 文件。

## 2026-12-27 · Tahoe 83WW ACPI 与 USB 实测

- 新增 [604 字节 APIC 实测配置](BIOS-VERSIONS.md#apic604)及完整 EFI 生成工具，包含电池、AWAC 和 RHUB 修复。标准版仍针对 856 字节 APIC。

- [14 口映射与回退步骤](BIOS-VERSIONS.md#usb14)。仅 Tahoe 83WW 关闭 XhciPortLimit。两套 83WW 的 TXHC port-count 均改为 5。
- 四份配置清理驱动注释中的非法字符。发布检查覆盖 APIC、PC02 和 USB 映射。
- 两个 Recovery 驱动安装脚本按 APFS 卷组配对，需带上同目录的 recovery-volumes.sh。补充 NMXAudio 共存记录。

## 2026-12-22（续）— 26-78WW 同步 NullMoth 1401 的显卡参数与 kext

- 将 26-83WW 的 NullMoth 1401 改动同步到仓库 `EFI-Tahoe-78WW/`（板级 ACPI/USB 等差异保持原样）：
  - 新增 `Kexts/NMTrust.kext`：`com.nullmoth.NMTrust 1.0.0`，x86_64，`MinKernel 25.0.0` / `MaxKernel 25.99.99`，`Kernel > Add` 中位于 `Lilu.kext` 之后、Enabled；
  - `Tools/NullMothSafe.efi`：27,648 B `f99c1fa3…` → **29,184 B `54f03812…`**；
  - `config.plist`：`1d635f48…` → `64fa48d2…`（47,917 B）。语义变化仅两处：新增 `NMTrust.kext` 条目 + `boot-args` 末尾追加 `nvrmtgp=1 nvrmgps=1 nvrmnvpcf=1`；其余（含 ACPI、CpuTopologyRebuild/CpuTscSync/LegionCpuPower、SMBIOS 16,4、TSC_sync_margin=0）不变。
- 现在 26 的两份（`EFI-Tahoe-78WW`、`EFI-Tahoe-83WW`）NullMoth 1401 参数与 kext 一致；CPU 拓扑两边原本已一致（78WW 的 ACPI 走预打补丁 DSDT、不替换 MADT，故无 `APIC-CPU24.aml`）。
- 15 两份（`EFI-Sequoia-78WW`、`EFI-Sequoia-83WW`）不动（`NMTrust` 仅 Darwin 25 适用）；测试 15 也不动；测试 26 仍与仓库 26-83WW 逐文件一致。
- 文档：`README.md` §7、`README-macOS26-Tahoe.md`、本文件；`SHA256SUMS.txt` 重算。

## 2026-12-22 — 26-83WW 同步 NullMoth 1401 改动（NMTrust / 新 NullMothSafe / 3 个 nvrm 参数）；清理 macOS 垃圾文件

- 来源：`E:\macos\EFI\EFI-83WW-test\EFI-Tahoe-83WW` 上由 NullMoth 1401 在 19:08–19:14 写入的改动；已同步到仓库 `EFI-Tahoe-83WW/`。同步后**测试 26 与仓库 26-83WW 逐文件一致（215 个文件）**；测试 15 与仓库 15 仍一致（210 个文件，未改动）。
- `Kexts/NMTrust.kext`（新增）：`com.nullmoth.NMTrust 1.0.0`，x86_64，`MinKernel 25.0.0` / `MaxKernel 25.99.99`，`Kernel > Add` 中位于 `Lilu.kext` 之后、Enabled；注释 “NullMoth: code signing stays on, only the driver files are let through”。
- `Tools/NullMothSafe.efi`：27,648 B `f99c1fa3…` → **29,184 B `54f03812…`**（1401 随附新版）。
- `config.plist`：48,506 B `df4c73c0…` → **49,065 B `4f3925ab…`**。语义变化仅两处：新增 `NMTrust.kext` 条目 + `boot-args` 末尾追加 **`nvrmtgp=1 nvrmgps=1 nvrmnvpcf=1`**。其余 ACPI / Drivers / 其它 Kexts / Quirks / NVRAM 其它项 / PlatformInfo / UEFI 逐项比对零差异。
- 范围：仅 `EFI-Tahoe-83WW`（26-83WW）更新；`EFI-Tahoe-78WW`、`EFI-Sequoia-78WW`、`EFI-Sequoia-83WW` 与测试 15 不动。
- 清理：删除测试 EFI 中 macOS 生成的 AppleDouble `OC/Tools/._NullMothSafe.efi`；1401 生成的 4 个 config 备份移到 `EFI-83WW-test\_backup\1401-nullmoth-20261222\`（不进仓库）。
- 文档：`README.md` §7、`README-macOS26-Tahoe.md`、本文件；`SHA256SUMS.txt` 重算。
- 一并提交：`tools/install-nullmoth-from-recovery.sh`、`tools/recovery-setup-26.sh`（此前已在 `SHA256SUMS.txt` 中列出但未被 git 跟踪）。

## 2026-12-19（续）— 修复版 VoodooI2C 重编成功：四份 EFI + 两份测试 EFI 换用「触控板 GPIO 中断 + 双功放立体声」

- 编译输入 `E:\macos\VoodooI2C-fixed-20261219\`：`feat/meteor-point-s` `0ba1a67` + `0001-dual-resources-and-arrow-lake.patch` 重编，核心 **`319796d7…`（149,176 B）**（CLT clang 手工构建，未签名，OpenCore 注入）。
- 改动（仓库 `EFI-Sequoia-78WW` / `EFI-Sequoia-83WW` / `EFI-Tahoe-78WW` / `EFI-Tahoe-83WW` + 测试 `EFI-83WW-test\EFI-Sequoia-83WW` / `EFI-Tahoe-83WW`）：
  - `Kexts/VoodooI2C.kext` ← 修复版包整套（核心 `319796d7…` + 新 Info.plist + 插件 `VoodooGPIO 05f058ee…` / `VoodooI2CServices 18f87186…` / `VoodooInput 1df71152…`）；
  - `Kexts/VoodooI2CHID.kext` ← `af6d3352…`（219,408 B）；
  - `ACPI/SSDT-TPDG.aml`（`3a943576…`，184 B）加入，`ACPI > Add` 启用；
  - boot-args：四份去掉 `-vi2c-force-polling`，加 `-vgpio-mtp-allow-irq`。
- **实测通过（BIOS 83WW + macOS 26.7.3）**：`InputSource = Interrupt`、`InterruptResetStatus = 0`；`SPKR` 两个 nub（52 / 53，`i2cResourceCount = 2`），两个 `AW88399Driver` 实例；`afplay` 左右声道正常；不再卡死。
- 保留：26 的 Wi-Fi `44ff4705…`、蓝牙 2.8.1 Debug。
- 文档：README §2 / §3.1 / §3.8 / §7 / §12、`README-macOS26-Tahoe.md`、`docs/EFI-DETAILS.md`、`docs/TROUBLESHOOTING.md`、`docs/INSTALL.md`、本文件。

## 2026-12-19 — 26 的两份同步测试版：新 BE200 44ff4705 + 蓝牙 2.8.1（触控板中断套件试装后已回退）

- **触控板（26 两份，试装后已回退）**：曾整套换用 TouchpadInterrupt-20261214——下列各项均已撤销，最终状态见文末「同日回退」
  - 新增 `ACPI/SSDT-TPDG.aml`（184 B，`3a943576…`），`ACPI > Add` 启用；
  - `VoodooI2C.kext` → `c14e5f10…`（151,064 B），插件 `VoodooGPIO` → `05f058ee…`（385,040 B）、`VoodooI2CServices` → `18f87186…`、`VoodooInput` → `1df71152…`；
  - `VoodooI2CHID.kext` → `af6d3352…`（219,408 B）；
  - boot-args：**去掉 `-vi2c-force-polling`，加 `-vgpio-mtp-allow-irq`**。
- **Wi-Fi（26 两份）**：`AirportItlwm.kext` → **`44ff4705…`**（25,085,648 B，20261216-80b82f201 构建）。
- **蓝牙（26 两份）**：`BlueToolFixup.kext` → **2.8.1 Debug**（`ebbbb396…`，86,160 B，构建 `84ee03a`）；`IntelBTPatcher-BE200-25x` 仍禁用。
- 15 的两份未动。
- ⚠️ 待验证：新 `VoodooI2C` 二进制里没有旧版的 dual-resource 特征字符串（`i2cResourceCount` / `Too many I2C Serial Bus resources`），26 的 AW88399 双功放（SPKR 0x34/0x35）可能受影响，需实测 `ioreg -l -w0 -r -c VoodooI2CDeviceNub` 是否仍有两个 nub。
- 文档：README §2 / §3.1 / §3.4 / §3.8（新增）/ §7 / §12；`README-macOS26-Tahoe.md`、`docs/EFI-DETAILS.md`、`docs/TROUBLESHOOTING.md`、`docs/INSTALL.md`、本文件。
- **同日回退（触控板中断套件）**：
  - 实测新 `VoodooI2C` 缺 dual-resource 补丁 → 26 外放单声道；
  - 应急把核心二进制换回补丁版 `231c3ff0…`（其余保持新版）→ 实机**一用触控板就卡死**，放弃混合；
  - **已整套回退**到 2026-12-14 之前的状态：`VoodooI2C.kext` `231c3ff0…`（含插件 `VoodooGPIO 502931d0…`/`VoodooI2CServices 08325287…`/`VoodooInput 2e43a7eb…`）+ `VoodooI2CHID.kext` `1ba930b0…`；删除 `SSDT-TPDG.aml` 及其 `ACPI > Add` 条目；boot-args 去掉 `-vgpio-mtp-allow-irq`、恢复 `-vi2c-force-polling`。
  - 保留本次有效的改动：Wi-Fi `44ff4705…`、蓝牙 2.8.1 Debug。
  - 以后要再试中断套件：需把 `patches/VoodooI2C/0001-dual-resources-and-arrow-lake.patch` 打进最新 VoodooI2C 源码重编（单一新版二进制），不要再混用旧核心。

## 2026-12-14 — 雷电 4 / USB4 实测可用（LNLUSB4.kext 入 83WW 两份）；26-83WW Wi-Fi 换 e66b96b1

- 新增 `LNLUSB4.kext`（`io.github.megabook.LNLUSB4` 0.7.2，`e1c7f1bc0803df74`，137,384 B）：
  - 移植自 [yuanshuai2017/LNLUSB4](https://github.com/yuanshuai2017/LNLUSB4)（原为 Lunar Lake-M），Arrow Lake-HX 移植：
    `Info.plist` 的 `IOPCIMatch` 加 `0x7ec28086`；`discoverTRPBridges()` 映射 TRP0/1 到 `0x7ec4/0x7ec5`；
  - 放入 `EFI-Sequoia-83WW/` 与 `EFI-Tahoe-83WW/`，`Kernel > Add`：15 份 `MinKernel 24.0.0 / MaxKernel 24.99.99`，26 份 `25.0.0 / 25.99.99`，`Arch x86_64`；
  - **实测（83WW + macOS 15 / 26）**：雷电口识别为 USB4 / 雷电 4，40 Gbps 双通道 + PCIe 隧道可用，`system_profiler SPThunderboltDataType` 有设备；
  - 紧急开关：boot-args `-lnlusb4_off`；或 `Enabled=false`；
  - 同日稍后 `EFI-*-78WW` 两份也装入同一份 `LNLUSB4.kext`（`MinKernel 24.0.0` / `25.0.0`），**未在 78WW 上实测**（两份 EFI 的 ACPI 配方不同）。
- `EFI-Tahoe-83WW` 的 `AirportItlwm.kext`：`eb65366d` → **`e66b96b1`**（25,050,584 B，2026-12-09 构建）；26-78WW 仍为 `eb65366d`。
- 文档：README §2 / §3.7（新增）/ §7 / §9 / §12 / §14；`README-macOS26-Tahoe.md`、`docs/EFI-DETAILS.md`、`docs/BIOS-VERSIONS.md`、`docs/INSTALL.md`、`docs/TROUBLESHOOTING.md`。

## 2026-12-09 — 四份 EFI 内置 LegionCpuPower 0.4.2（解 30 W 功耗墙 + HWP 单位修复）

- 来源：[watchthelight-labs/WTLLegionCpuPower](https://github.com/watchthelight-labs/WTLLegionCpuPower) v0.4.2（ISC）。
- 新增 kext `LegionCpuPower.kext`（`org.watchthelight.LegionCpuPower`，exe 52,896 B，`6802e6f9…`）：
  - **MCHBAR+0x59A0 的 30 W package 功耗墙** → 抄 MSR `0x610` 的 120 W / 168 W；
  - **HWP 单位错配**（P 核 3.3 GHz / E 核 3.8 GHz 封顶）→ 按每核真实单位写 `IA32_HWP_REQUEST`。
- `Kernel > Add`：紧跟 `Lilu.kext`；**15 的两份 `MinKernel 24.0.0`**、**26 的两份 `25.0.0`**，`MaxKernel 25.99.99`。
- 15 上 HWP 部分不生效（缺 Darwin 25 内核符号 `_xcpm_hwp_enabled`），只解功耗墙。
- 排错：`-legioncpunohwp` / `-legioncpunopl` / `-legioncpunofan` / `-legioncpuoff`；运行期 `sysctl debug.legioncpu.*`。
- 风险：跨核写 MSR 用 `mp_rendezvous_no_intrs`，核心不响应会 panic（0.4.2 已把频率降到 60 s 一次）；遇到相关 panic 加 `-legioncpunohwp`。
- 文档：README 新增 §3.6、§12、§14 致谢；本文件。

## 2026-12-08 — CPU 性能与电源管理：ForceBoost 关闭、SMBIOS 16,4、SSDT-PLUG 收到 24 对象

- `Kernel > Quirks > AppleXcpmForceBoost`：`true` → **`false`**（四份 EFI），不再强制满睿频，避免撞温度墙后降频。
- `PlatformInfo > Generic > SystemProductName`：`MacBookPro16,2`（4 核 28 W 级）→ **`MacBookPro16,4`**（MacBook Pro 16" 2019，8 核 45 W）。
  实测 `MacBookPro16,1`（6 核 45 W）与之无性能差别。
- `ACPI > SSDT-PLUG-ALT.aml`：48 个 `C0xx` 处理器对象 → **24 个**（`0c062335f9ed9d30`，1,600 B）。
- 影响：`EFI-Sequoia-78WW/`、`EFI-Sequoia-83WW/`、`EFI-Tahoe-78WW/`、`EFI-Tahoe-83WW/` 四份。
- 换机型后需用 `GenSMBIOS` 重新生成三码（iServices 用）。
- 文档：README §1 / §3.5（新增）/ §12。

## 2026-12-06（二）— 26-83WW：换 Eric Wi-Fi / 蓝牙，新增隔空投送（仅 iPhone→Mac）与空间音频

- Wi-Fi：`AirportItlwm-Tahoe-BE200.kext` → **`AirportItlwm.kext`（`eb65366d`，20,173,000 B）**，
  `MinKernel 25.4.0` / `MaxKernel 25.99.99`；`EFI-Tahoe-83WW/` 与 `EFI-Tahoe-78WW/` 都生效。
- 蓝牙：FixA2DP → **Eric `1e578f0`（2.7.3，84,600 B）**，默认开启本地 System 钥匙串读取、硬件 IRK 解析列表、
  FastConnect A2DP 修复、**AirPods 空间音频 / 头部追踪**。
- **`IntelBTPatcher-BE200-25x.kext` 禁用**（与新 BlueToolFixup 的 bluetoothd 补丁冲突）；`IntelBluetoothFirmware-2.5.1` 保留启用。
- boot-args：加 `-itlawdl`（隔空投送）、加 `TSC_sync_margin=0`（配 `CpuTscSync`）、去掉 `itlwm_he=1`（新驱动默认开 HE）、不含 `-v`。
- 能力：**隔空投送（仅 iPhone → Mac）**、**空间音频**；Mac 端发现 iPhone 正常。
- **`EFI-Tahoe-78WW/` 同日也换成同一套驱动**：Wi-Fi `eb65366d`、蓝牙 Eric `1e578f0`、禁用 `IntelBTPatcher`、boot-args 与 83WW 一致。
- 文档：README §0/§3.1/§7/§9/§12、`README-macOS26-Tahoe.md` 顶部提示、`docs/EFI-DETAILS.md`。

## 2026-12-06 — 15 的两份：Wi-Fi `1b9ae698` + Eric 蓝牙，修复 Mac 发现 iPhone / 热点 / 空间音频

- Wi-Fi：`AirportItlwm.kext` → **`1b9ae698`（x86_64，20,599,968 B）**，`MinKernel 24.4.0`（macOS 15.4+），`MaxKernel 24.99.99`；
  影响 `EFI-Sequoia-78WW/` 与 `EFI-Sequoia-83WW/`。
- 蓝牙：`BlueToolFixup` → **Eric 20261206 构建**（2.7.3，85,744 B）；默认开启本地 System 钥匙串读取、硬件 IRK 解析列表、
  FastConnect A2DP 修复、**AirPods 空间音频 / 头部追踪**。
- **`IntelBTPatcher.kext` 在 15 的两份里禁用**（与新 BlueToolFixup 的 bluetoothd 补丁冲突）；`IntelBluetoothFirmware` 保留启用。
- 能力：**Mac 端发现 iPhone 修复**（双向发现）、**支持连接个人热点**、**空间音频可用**；隔空投送**实测速率约 1 MB/s**（早期约 60 KB/s），传输仍以 iPhone → Mac 为主。
- boot-args：`-itlawdl`（可选 `-itlawdlcoex`），**没有 `-v`**；`-itlawdlllw` / `-itlawdlstanding` 已从这版驱动移除。
- 文档：README §0/§2/§3.1/§3.4/§7/§9/§12、`docs/EFI-DETAILS.md`、`docs/BIOS-VERSIONS.md`、`docs/TROUBLESHOOTING.md`。

## 2026-11-29 — 15 的两份换 Wi-Fi `ac9f096` + 蓝牙 2.7.5（隔空投送提速，仍单向）

- Wi-Fi：`AirportItlwm.kext` 换到 Eric-AirportItlwm 社区测试 **`ac9f096`**（2026-11-28，2.4.0 Debug），
  `MinKernel` 提到 **24.4.0**（**要求 macOS 15.4+**），`MaxKernel 24.99.99`；影响 `EFI-Sequoia-78WW/` 与 `EFI-Sequoia-83WW/`。
- 蓝牙：`BlueToolFixup` 换到 **2.7.5 Debug**（2026-11-28，59,432 B），仍认 `-btlfxa2dpcheck`；
  26 的两份保持 2.7.3 FixA2DP 不动。
- 驱动侧改动：**AWDL 只用 Skywalk 数据面、移除旧 BSD 回退**；不再阻止系统附着 `awdl0`，收包时做 IPv6 邻居记录；
  恢复首次发现扫描的共享处理；BE201 修正 PRPH 地址读取（对 BE200 无影响）。
- 效果：**隔空投送速度明显提升**，但**仍然只支持 iPhone → Mac**；Mac → iPhone 仍停在 `SYN_SENT`。
- boot-args：15 的两份保持 `-itlawdl`，**不带 `-v`**，也不带 `-itlawdlllw` / `-itlawdlstanding`。
- 文档：README §0/§2/§3.1/§3.4/§7/§9/§12、`docs/EFI-DETAILS.md`、`docs/BIOS-VERSIONS.md`、`docs/TROUBLESHOOTING.md` 同步。

## 2026-11-21（二）— 26 的两份 EFI：`CpuTscSync` 与 `TSC_sync_margin=0` 统一保留

- 一度在 26 的两份里删掉 `CpuTscSync.kext`（并去掉 `TSC_sync_margin=0`），随后按实测需要**恢复**：
  `CpuTscSync.kext` 条目与 kext 目录都在，`Enabled=true`。
- boot-args 统一：**26-78WW 补上 `TSC_sync_margin=0`**，26-83WW 本来就有；
  现在 26 的两份 boot-args 完全一致，15 的两份都不带该参数。
- `ProvideCurrentCpuInfo` 本来就是 `true`。
- **最终状态（同日再调）**：26 的两份**也启用 `CpuTopologyRebuild.kext`**，与 15 的两份一致；
  `TSC_sync_margin=0` **从 26 的两份移除**（`CpuTscSync.kext` 保留），至此四份 EFI 都不带该参数。
- 文档：README §7（26 参数块 + 参数表）、`docs/BIOS-VERSIONS.md`、`docs/EFI-DETAILS.md` 同步。

## 2026-11-21 — 15-83WW 同步蓝牙与 Quirks 调整（Wi-Fi 驱动不动）

- **蓝牙三件套**：`IntelBluetoothFirmware` 升到 **2.5.1**（11,172,264 B），`BlueToolFixup` 换成 2026-11-21 构建
  （58,200 B，仍认 `-btlfxa2dpcheck` 与 `-btlfxnointel`），并把 `BlueToolFixup` 在 `Kernel > Add` 里排到
  `IntelBTPatcher` / `IntelBluetoothFirmware` 之后（原来在第 6 位）。影响范围仅 `EFI-Sequoia-83WW/`。
- `CpuTopologyRebuild.kext` 由**关闭改为启用**。
- `Kernel > Quirks > XhciPortLimit` 一度改为 **0**，经确认本机 OpenCore 1.0.8（≥0.9.3，补丁为重新实现的版本）有效，**已改回 `true`**；
  本机 XHCI / XHC2 各映射 24 口，超过 macOS 的 15 口上限，关掉会丢 `SS02`–`SS10` 那批端口。
- boot-args 移除 `TSC_sync_margin=0`（15 的 83WW 实测不再需要；26 的 83WW 仍保留）。
- **Wi-Fi 驱动保持 1a8d398 不动**（测试用的 0887fb1 及 AWDL 测试参数 `-itlawdlllw` / `-itlawdlstanding`
  不进入正式包）。
- **78WW 的 15 EFI（`EFI-Sequoia-78WW/`）同步上述蓝牙三件套、kext 顺序与 `CpuTopologyRebuild`**；
  **ACPI 一律不动**：78WW 走「预打补丁 DSDT」，83WW 走「APIC 替换 + 两条 PC02」，两者不能互换。

## 2026-11-20 — 15 的两份 EFI 换上「隔空投送尝鲜版」Wi-Fi 驱动

- 驱动：`AirportItlwm.kext`（Eric-AirportItlwm 社区测试 `1a8d398`，2.4.0 Debug，`com.zxystd.AirportItlwm`），
  替换原来的 `AirportItlwm-Sequoia-BE200.kext`；`Kernel > Add` 条目同步改名，`MinKernel 24.2.0` / `MaxKernel 24.99.99`。
  影响范围：`EFI-Sequoia-78WW/` 与 `EFI-Sequoia-83WW/` 两份；26 的两份不变（仍是 `AirportItlwm-Tahoe-BE200`）。
- boot-args：**移除 `itlwm_he=1`**（这版默认开 HE），**新增 `-itlawdl`**（打开 AWDL）。
  不要加 `-itlawdlllw`（AWDL 低延迟，上游默认关，曾出过 `wifip2pd` 内核 panic）；不要加 `-itlawdlstanding`（常驻链路实验开关）。
- 能力边界（社区实测 + 交接文档）：
  - **只支持 iPhone → Mac**；Mac → iPhone 会停在 `SYN_SENT`（常驻链路发送不完成）；
  - **速度很慢**：ROC 模式 2.4 GHz 约 60 KB/s（1.5 MB 照片、20 MB 传输都是这个量级）；
  - **必须用 2.4 GHz** 测；5 GHz 主站下 ROC 窗口与对端 AW 对不上，搜不到设备；
  - 已知仍需「关开一次 Wi-Fi」才能被 iPhone 扫到；「Mac 看不到 iPhone / 传完就消失」是已知现象。
- 文档：`README.md` 增加「隔空投送尝鲜版」说明块（能力边界与开关），并更新了 kext 名称与 HE 相关表述。

## 2026-11-17 — 新增 `finish-setup.sh`：没驱动时跳过 26 的设置界面

- 现象：macOS 26 全新安装、还没装 NVIDIA 驱动时，语言选择 / Setup Assistant 画不出来（黑屏 + 光标），
  而驱动只能在系统跑起来之后装，形成死循环。
- 新增 `finish-setup.sh`（来自 1401 工具链，内容与 1401 盘里那份一致）：
  - 自动定位 `Role: Data` 的目标卷（中文卷名也可），必要时自己挂载；
  - 用 `dscl` 建 **管理员** 账号（UID 501）+ 家目录；
  - 默认写 `kcpassword` + `autoLoginUser`（自动登录），跳过同样画不出来的登录窗口；
  - `touch .AppleSetupDone`，让下次启动直接进桌面；
  - 对已有账号或已 `.AppleSetupDone` 的系统直接退出，不改动任何东西；`dscl` 失败会回滚已建的账号。
- 用法：`sh "/Volumes/<U盘>/finish-setup.sh"`（Recovery → 终端），按提示输入账号与密码，重启。
- 2026-11-17 实测（BIOS 83WW + macOS 26）：建号 → 重启 → 走完剩余配置界面 → 进桌面（**1–3 FPS**，
  固件帧缓冲在推像素）→ 在桌面用 1401 Mac app 装 NullMoth → 恢复正常帧率。
- 文档同步：`README.md` §5.1、`README-macOS26-Tahoe.md` 步骤 2.5、`docs/INSTALL.md` §5.2。
- 注意：自动登录会把密码以可逆形式写到盘上（`/private/etc/kcpassword`），装好驱动后应关闭并删除；
  不想要自动登录时加 `--no-autologin`。

## 2026-11-16 — 新增 `EFI-Sequoia-83WW/`（macOS 15 + BIOS 83WW）

- 背景：**BIOS 83WW + macOS 26 + 未装 NVIDIA 驱动 = 黑屏只剩光标**。26 上排除了 `IONDRVSupport`
  之后没有可用的合成后端（Apple 的通用加速器 `IOVersatile` 依赖 Apple Silicon 的 DCP，x86_64 上加载不了），
  所以"先点亮桌面再装驱动"这条路在 26 上走不通；15 上通用帧缓冲仍然可用，没有驱动也能进桌面（1–3 FPS）。
- 新增目录 `EFI-Sequoia-83WW/EFI`：以 `EFI-Sequoia-78WW/` 为基线，`ACPI/` 换成 83WW 配方
  （无 `DSDT.aml`、`APIC-CPU24.aml`、`ACPI>Delete` 丢 `DMAR` 并替换 856 字节 `APIC`、10 条 `ACPI>Patch` 含两条 `PC02`），
  `UTBMap`/`USBToolBox` 换成 83WW 端口表（`TXHC` 5 口），`boot-args` 追加 `TSC_sync_margin=0`（配 `CpuTscSync`）。
- `Kernel>Block` 只有 `AppleEthernetRL`（**不排除** `IONDRVSupport`）—— 这是"无驱动也能出慢桌面"的前提。
- 附带 `config-with-driver.plist`：装好驱动后若要屏蔽 `IONDRVSupport`（`Exclude`，`MinKernel 20.0.0`）可直接换用。
- 用途定位：**过渡站**。15 上装好 NullMoth → 升级到 26 → 换回 `EFI-Tahoe-83WW/` 并在 26 上重跑一次 `install.sh`
  （15 装的是 15 的 `NVAccel`，26 需要 26 的，否则会出现"驱动加载成功但桌面全黑"）。
- 实测：2026-11-16 在 **BIOS 83WW + macOS 15** 上进入桌面（慢，1–3 FPS），触控板与雷电口可用。
- 三份 EFI 默认不带 `-v`（2026-11-09 起），本份同样不带；排错时临时加回即可。

## v1.0 — 2026-10-27

首个正式整理版，基于本机 2026-10-27 可启动、外放正常的 EFI 导出。

### 声卡

- 启用 `AW88399Driver.kext` 0.2：
  - 支持 I2C `0x34` / `0x35` 两颗 AW88399；
  - 内置 `aw88399_acf.bin`（152416 字节，SHA-256 `1e927c9bca76d868181c0f81df2bccef3cf19c7d0910219f229360c87babd42c`）；
  - 按 `IOAudioEngineState` 启停功放；
  - 发布 `AW88399Ready` / `AW88399AmplifierRunning` 等诊断属性。
- 启用 dual-resource 补丁版 `VoodooI2C.kext` 2.9.1：
  - SPKR 的 `0x34` / `0x35` 两个 I2C 资源分别发布 nub；
  - 保留 `7F4C–7F4F` 控制器匹配。
- 启用共享 DAC 分支 `AppleALC.kext` 1.9.8：
  - pin17（低音）与 pin14（高音）共用 DAC02；
  - 通过 `alcverbs=1` 镜像音量/静音；
  - 修复“声音很小、音调偏高、播放断续”。
- 修正 HDEF `layout-id` / `alc-layout-id`：
  - 由错误的 8 字节 ASCII `"0d000000"` 改为 4 字节 `0D 00 00 00`；
  - 保留 `PciRoot(0x2)` 与 `PciRoot(0x80)` 两个兼容路径。
- boot-args 增加 `alcverbs=1`。

### 其他

- Wi-Fi 使用 `AirportItlwm-Sequoia-BE200.kext` 2.4.0，`IOPCIMatch` 含 `0x272b8086`。
- 蓝牙：IntelBluetoothFirmware 2.5.0 + IntelBTPatcher 2.5.0 + BlueToolFixup 2.7.3。
- 触摸板：VoodooI2C 2.9.1 + VoodooI2CHID 1 + VoodooInput 1.1.7。
- 移除已禁用的 `NullMothLogo.efi` 及其配置项。
- 保留 `NullMothSafe.efi` 两个 NVIDIA 恢复入口。

### 发布整理

- 清空原机 SMBIOS 三码：
  - `SystemSerialNumber`、`MLB`、`SystemUUID` 为空；
  - `ROM` 为 6 字节零；
  - 使用前必须用 GenSMBIOS 生成自己的三码。
- 删除 `_preAudioBackup`、旧 `config.plist.bak-*`、`Logs` 内容。
- 新增 README、EFI 细节、声卡原理、安装、排错、第三方组件说明。
- 新增 `tools/check-audio.sh`。

### 实测结果

| 项目 | 结果 |
| --- | --- |
| macOS | 15.8（24H23，Darwin 24.6.0） |
| AppleALC | 1.9.8 |
| VoodooI2C | 2.9.1 |
| AW88399Driver | 0.2 |
| SPKR nub | 2 个（0x34 / 0x35） |
| `AW88399Ready` | Yes |
| 播放时 `AW88399AmplifierRunning` | Yes |
| `ALC287SharedDACPrimaryPin` | 23（pin17） |
| `ALC287SharedDACSecondaryPin` | 20（pin14） |
| `ALC287SharedDACLastError` | 0 |

### 已知问题

- NVIDIA 驱动不在本包内；当前系统显示 `No Kext Loaded`。
- 3.5 mm 耳机口、HDMI/DP 音频、睡眠/唤醒、长时间播放未在本版验证。
- `DSDT.aml` 为整机补丁表，升级 BIOS 后建议重新核对。

---

## 仓库发布 v1.0 — 2026-10-27

仓库从「三份变体 + Wi-Fi 修复文件包」重构为单一 EFI 发布。

### 删除

- 旧的三份 EFI 目录：`带NVIDIA驱动修改项EFI`、`不带NVDIA驱动修改项EFI`、`EFI-1401移除OCLP支持带NV驱动修改项`；
- 旧方案依赖的 `Wi-Fi修复-所需文件/`（OCLP-Mod 3.1.9 安装包、`Ventura.zip`、诊断脚本等）。

### 新增

- 单一 `EFI/`（直接放 ESP 根目录）、`docs/`、`tools/check-audio.sh`、`THIRD-PARTY.md`、`SHA256SUMS.txt`；
- README 重写：合并旧版硬件/BIOS/NVIDIA/注意事项等内容与本版 Wi-Fi、声卡修复说明。

### 声明

- **Wi-Fi（Intel BE200）已修复**：`AirportItlwm-Sequoia-BE200 2.4.0` 原生注入，不再需要 `IOSkywalkFamily` / `IO80211FamilyLegacy`，也不需要在系统侧安装 OCLP-Mod 或打 `Post-Install Root Patch`。
- **声卡（ALC287 + 双 AW88399）已修复**：外放高音/低音同时工作，音量与静音正常。
- **彻底移除对 OCLP 的依赖**：本包不含任何 OCLP/OCLP-Mod 组件，`csr-active-config` 只需 `0x0A43`。

---

## 2026-10-27 — 内屏亮度恢复

- `boot-args` 增加 **`nvrmacpibl=1`**：由 NullMoth 的 NVKMS 自己注册内屏背光，**亮度滑块与键盘亮度键恢复可用**。
  （参考同平台 Legion 5 15IAX10 + NullMoth 的验证结论：本机内屏走独显、固件 DSDT 里只有一个空的 `_BCM` 桩，SSDT-PNLF 方案不适用。）
- **前提**：必须已安装 NullMoth 驱动；未装驱动时该参数不生效，滑块仍为灰色。
- **回退**：NullMoth 只在此参数存在时才读 GPU 的 ACPI `_DSM` / `_DOD`（默认关闭，避免少数机器在 GPU 启动阶段挂住）。若加入后开机卡在 GPU 启动阶段，删掉该参数即可。
- 同步更新：README（功能状态 / 启动参数 / NVIDIA 说明 / 更新记录）、`docs/EFI-DETAILS.md`、`docs/TROUBLESHOOTING.md`（新增 5.3 内屏亮度）。

---

## 2026-10-27 晚 — Wi-Fi 驱动升级：修复 Wi-Fi 6 连接不稳，加入 6 GHz 支持

### 驱动

- 换入新的 **`AirportItlwm-Sequoia-BE200.kext`（2.4.0 `_FIX3_20261027`，x86_64）**，替换旧构建。
- **驱动来源**：<https://github.com/Ersiter/AirportItlwm-BE200> —— BE200 专用分支，目前为**内测阶段**，尚未合并进 `OpenIntelWireless/itlwm` 主仓库，也没有对应正式 release（所以上游主仓库看不到这版）。README 与 `THIRD-PARTY.md` 已补上该仓库链接。
- 修复内容（来自驱动发布说明）：
  - **初始四次握手末包的发送与装钥时序** —— 之前表现为连上就掉、认证反复、DHCP 拿不到地址；
  - **离网时旧状态请求仍在执行** —— 切网/断网后的残留状态会让下一次关联失败。
- 保留 **6 GHz 被动扫描与结果上报**（`AirportItlwm-WCLScan6GHzMap`、`WCLChannels6GHz`、`HWScan6GHzCount`）。

### 启动参数

- 新增 **`itlwm_he=1`**：打开 HE / 802.11ax（Wi-Fi 6），也是 6 GHz（Wi-Fi 6E）能力集的入口。去掉会退回 11ac。
- 驱动只认 `itlwm_he` / `itlwm_cc` / `itlwm_tsleep` 三个参数；区域可用 `itlwm_cc=XX` 指定。

### 已知限制（上游）

- 6 GHz 目前**只做被动扫描与上报，实际关联未验证**；
- 纯 **WPA3-SAE 未实现**（WPA2-Personal / Enterprise 可连）；
- **Wi-Fi 7（EHT）未测试**；没有隔空投送 / AWDL。

### 同步更新

- `EFI/OC/config.plist`：kext 换新 + `boot-args` 追加 `itlwm_he=1` + kext 注释标注 `_FIX3_20261027`；
- README（Wi-Fi 章节 / 功能状态 / 启动参数 / 已知限制 / 更新记录）、`docs/EFI-DETAILS.md`（kext 表 + 参数表）、`docs/TROUBLESHOOTING.md`（新增 3.2.1 Wi-Fi 6 与 6 GHz）。

---

## 2026-10-31 晚 — Wi-Fi 升到 `_FIX26_20261031`（15 / 26 两份同步）

- 两份 EFI 的 Wi-Fi kext 都换到 **2.4.0 `_FIX26_20261031`**：`EFI-Sequoia/` 用 `AirportItlwm-Sequoia-BE200`，`EFI-Tahoe/` 用 `AirportItlwm-Tahoe-BE200`。
- 主要修复：**端口授权**（此前 WPA2/WPA3 关联与认证都过，但链路不建立、DHCP 拿不到地址）；RX 设备状态校验拒绝全 1 读数；直通模式只解析固件实际写入的数据；关联态扫描离/回主信道时长成对下发；接受 Cisco/Apple **Fast Lane**；高带宽信道块非法时自动 160→80→40→20 降带宽。
- 继承：BA 会话/重排计时器、MPDU 载荷边界、密钥槽重置、国家码以固件答复为准、6 GHz 开机后主动通知重读、6 GHz 后台扫描只扫 PSC、连接前结清扫描、密钥安装排队、离开 WPA3/PMF 发保护性解除关联帧、默认关闭省电、WPA3-Personal（SAE/H2E）。
- 仍为公测：Wi-Fi 7（EHT/MLO）；**macOS 15 不支持 Wi-Fi 7**。
- 同步更新 README（Wi-Fi 段 / 状态表 / 更新记录）、`README-macOS26-Tahoe.md`、`docs/EFI-DETAILS.md`、`THIRD-PARTY.md`。

---

## 2026-10-31 晚 — macOS 26 蓝牙换 FixA2DP，修 AirPods「连上没声」

- `EFI-Tahoe/EFI/OC/Kexts/BlueToolFixup.kext`：`BE200 stored-key 实验版（39,808 B，`-btlfxbe200key`）` → **FixA2DP 2.7.3（42,464 B，`-btlfxa2dpcheck`）**。
  原理：Apple 的 `bluetoothd` 在 AirPods 这类 Fast-Connect 设备重连时会先做 `HCI_Read_Clock`，Intel 控制器返回不了这个时钟，于是 A2DP 不发布音频；补丁把这道门控改成成功路径。
- `EFI-Tahoe` 的 `boot-args`：**去掉 `-btlfxbe200key`、加 `-btlfxa2dpcheck`**；`-ibtcompatbeta` 保留；`-btlfxbeta` 在 26.x 不需要。
- `IntelBluetoothFirmware-2.5.1` / `IntelBTPatcher-BE200-25x` 保持不动（与修复包 `SHA256.txt` 一致）。
- 代价：丢掉 BE200 stored-key 那条实验补丁；两条分支目前没有合并版，只能二选一。回滚备份在仓库外 `EFI/_backup-bluetooth/BlueToolFixup-BE200-Darwin25-20261016.kext`。
- 同步更新 README（26 启动参数块 + §3.4 蓝牙）、`README-macOS26-Tahoe.md`（kext 表 / 启动参数 / 变更记录）、`docs/EFI-DETAILS.md`、`docs/TROUBLESHOOTING.md`。

---

## 2026-10-29 — Wi-Fi `_FIX18_20261029` + 蓝牙 A2DP 修复

### Wi-Fi（BE200）

- 换入 **`AirportItlwm-Sequoia-BE200.kext` 2.4.0 `_FIX18_20261029`**（内测分支 <https://github.com/Ersiter/AirportItlwm-BE200>）。
- 相对 Fix3 / 社区 Fix11 的变化：
  - **6 GHz**：扫描按频段与信道正确映射，自动候选纳入 6 GHz；修正「加入 11ax 网络后 6 GHz 信道从可用列表消失」；
  - **断连**：发送队列排空失败不再引发整卡重启；固件异常时不再重复触发恢复；
  - **扫描期误判**：修正扫描过程中把正常状态误判为整卡故障并重启（那几秒网卡对外不可用，关联请求全部失败）——这是 Wi-Fi 6 不稳的主要来源；
  - **连接状态**：正确上报成功 / 失败 / 取消；
  - **监管域**：国家码变更的恢复与重复通知处理；
  - **SAE**：重复 Commit/Confirm 与重试处理，失败不在驱动内降级到 PSK；补上 **H2E（Hash to Element）**，AP 要求 H2E 时自动切换并重发 Commit。
- boot-args 保持 `itlwm_he=1`（HE / 802.11ax 与 6 GHz 能力入口）。
- **WPA3（SAE）实测仍不可用**（驱动侧虽已实现 SAE/H2E）：连接热点请用 **WPA2-Personal（AES）**；WPA3/WPA2 混合模式也可能协商到 WPA3 而失败，建议把热点加密固定为 WPA2 或单独开一个 WPA2 SSID。
- 6 GHz 实际关联仍待现场验证；Wi-Fi 7/EHT 未测试。

### 蓝牙（A2DP）

- 换入 **`BlueToolFixup.kext` 2.7.3 FixA2DP**（<https://github.com/hexxyan/BlueToolFixup-FixA2DP>，基于 acidanthera/BrcmPatchRAM）。
- 修「Intel 蓝牙 + AirPods Pro 2（8B39 等）：能连上、能切降噪、音量正常，但放音频没声音；音频会话一断就彻底没声」——macOS 蓝牙栈在第三方控制器上的 A2DP 会话恢复缺陷。
- boot-args 增加 **`-btlfxa2dpcheck`**（补丁靠该参数启用；没有它补丁不生效，也不影响其它蓝牙功能）。
- `Kernel>Add` 里 `BlueToolFixup` 的 `MinKernel` 由 21.0.0 调整为 **19.0.0**（与补丁包建议一致），`IntelBluetoothFirmware` / `IntelBTPatcher` 不动。

### 同步更新

- `EFI/OC/config.plist`：两个 kext 换新 + boot-args 增加 `-btlfxa2dpcheck` + 条目注释更新；
- README（功能状态 / Wi-Fi 章节 / 新增 3.4 蓝牙 A2DP / 启动参数 / 已知限制 / 更新记录）；
- `docs/EFI-DETAILS.md`（kext 表、Kernel/Add 说明、参数表）、`docs/TROUBLESHOOTING.md`（3.2 与 3.2.1 更新、新增 3.3.1 A2DP）、`THIRD-PARTY.md`。

---

## 2026-10-29 — 文档补记：WPA3 不可用，推荐 WPA2

> 已被 2026-10-30 的 `_FIX22_20261030` 取代：**WPA3-Personal 现已实测可用**（见下一条）。

- 按实测结论更正文档：**WPA3（WPA3-Personal / SAE）目前仍不可用**，连接 Wi-Fi 热点请使用 **WPA2-Personal（AES）**（WPA2-Enterprise/PEAP 也可）。
- WPA3/WPA2 混合模式可能协商到 WPA3 而失败；建议把热点加密固定为 WPA2，或单独开一个 WPA2 的 SSID。
- 同步更新：README（Wi-Fi 状态行、§3.1「连接建议」、§9 已知限制、§12 更新记录）、`docs/TROUBLESHOOTING.md`（3.2 与 3.2.1）、`docs/EFI-DETAILS.md`。

---

## 2026-10-30 — Wi-Fi `_FIX22_20261030`：WPA3-Personal（SAE）实测可用

### 驱动

- 换入 **`AirportItlwm-Sequoia-BE200.kext` 2.4.0 `_FIX22_20261030`**（内测分支 <https://github.com/Ersiter/AirportItlwm-BE200>）。
- **WPA3-Personal（SAE）默认走 H2E-only**，本机实测可连上；修正 AP RSNXE 的保存与四次握手校验（不再要求 AP 能力字节等于本机写死值）；CI 增加 SAE 主机测试。传统 **HnP** 隔离为默认不编译的实验兼容路径。
- **MLO / 6 GHz**：修正 MLO 关联请求长度、附属链路响应偏移与共享 AID；修正 PHY 频段比较漏掉 6 GHz。
- **EHT**：按协议检查 80/160/320 MHz 打孔位图，降宽后重新校验，避免向固件提交非法组合。
- 6 GHz 信道按固件与实际监管域许可，不建议伪造地区。

### 连接建议

- **WPA3-Personal（SAE）可用**，前提是 AP 支持 H2E；只支持 HnP 的老 WPA3 路由器连不上。
- **WPA2-Personal（AES）与 WPA2-Enterprise（PEAP）仍然完全可用**，可作为对照或保守选择。

### 仍待验证

- 6 GHz 实际关联、Wi-Fi 7 / EHT / MLO 未实测。

### 同步更新

- `EFI/OC/config.plist`：Wi-Fi kext 换新，条目注释标注 `_FIX22_20261030`。
- README（Wi-Fi 状态行、§3.1 驱动变化与「连接建议」、§9 已知限制、§12 更新记录）；`docs/TROUBLESHOOTING.md`（3.2 / 3.2.1 改为 WPA3 可用 + H2E 前提与对照方法）；`docs/EFI-DETAILS.md`、`THIRD-PARTY.md`。

---

## 2026-10-31 — 拆成 macOS 15 / 26 两份 EFI；Wi-Fi 升到 `_FIX24_20261030`

### 结构

- 仓库改为 `EFI-Sequoia/EFI/`（macOS 15.2+）与 `EFI-Tahoe/EFI/`（macOS 26.4+）两份并列，各自是 `BOOT/` + `OC/` 直接展开的形态（外层 `EFI` 目录可直接拷到 ESP 根目录，不用改名）；
- 两份的 ACPI（10 张表）、Booter、DeviceProperties、PlatformInfo、USB 端口图**完全一致**，差异只在 Wi-Fi / 蓝牙 / AppleHDA 这几组 kext 与 `boot-args`。

### macOS 26（新增）

- 实测**可以进桌面**；**未装 NullMoth 驱动时约 1–3 FPS**（固件/旧帧缓冲在推像素），装完驱动恢复正常；
- 换入 Tahoe 专用件：`AirportItlwm-Tahoe-BE200`、`IntelBluetoothFirmware-2.5.1`、`IntelBTPatcher-BE200-25x`、`SimpleHDA`、`NMHDA`、`AW88399Driver`(25.x)；
- `Kernel>Block` 增加 `com.apple.iokit.IONDRVSupport`（NullMoth 要求，防固件 framebuffer 抢 display 0）；
- `boot-args` 增加 `gfxrst=4`（装了 WhateverGreen 必需）、`-ibtcompatbeta`、`-btlfxbe200key`。

### Wi-Fi（两份都换）

- `AirportItlwm` 升到 **2.4.0 `_FIX24_20261030`**：国家码/监管域优先级（启动参数 → 固件 → 定位）与授权状态分离、监管请求被拒不再锁死后续更新、复位后硬件接管与定时器生命周期、RNR 邻居报告 → 6 GHz 定向探测、多链路信道/带宽统一校验、关闭 Wi-Fi 后 RX 中断队列；
- **明确：macOS 15 不支持 Wi-Fi 7（EHT/802.11be）**，驱动只到 802.11ax（Wi-Fi 6/6E）；26 上 EHT/MLO 仍为公测、未实测。

### 其它

- 两份 EFI 的 `Misc > Debug` 默认关闭（`Target=0`、`DisplayLevel=0`、`AppleDebug/ApplePanic=false`）；排错时改回 `67 / 2147483650 / true / true`；
- 新增 `README-macOS26-Tahoe.md`（26 包的改动清单、取舍、装驱动顺序、排错），并同步 README / `docs/EFI-DETAILS.md` / `docs/INSTALL.md` / `docs/TROUBLESHOOTING.md` / `THIRD-PARTY.md`；
- 清理 `config.plist.before-*` 备份文件，不随仓库发布。

---

## 2026-11-02 — 记录 BIOS 83WW 回归（触控板 + 雷电 USB3.2）

- 实测 BIOS 升到 **83WW** 后：内建 I2C 触控板消失（`ioreg` 无 `TPD0`）、雷电口只剩 USB 2.0、开机刷 `\_SB.UBTC._INI` / `AE_NOT_FOUND` 并拖延数十秒。
- 根因：83WW 固件把 `Device (PC02)` 包在 `If (PCHA)` 中，macOS 侧 `PCHA` 读 0 → `\_SB.PC02` 整段不加载 → `\_SB.PC02.I2C1.TPD0` 不存在；雷电 SS 通道同样未拉起。
- 三种 EFI 侧修法（拆 `If (PCHA)` / 离线预打补丁 DSDT / 在 `\_SB.PC02.I2C1` 下自建 `TPD1`）全部卡在 `\_SB.UBTC._INI` 的 `AE_NOT_FOUND` 连锁，确认无解。
- **回退 78WW 后触控板与雷电口 USB 3.2 均恢复**；实测 `UTBMap` 的 `TXHC` 用 3 口或 5 口都能正常识别 USB 3.2，仓库保持原版 3 口。
- 文档：README 第 6 节改为「BIOS 必须停留在 78WW」对照表 + 警告；`docs/INSTALL.md` Thunderbolt 行；`docs/TROUBLESHOOTING.md` 新增 1.0 节；`docs/EFI-DETAILS.md` DSDT 说明。

---

## 2026-11-01 — Wi-Fi 升到 `_FIX29_20261101`（15 / 26 两份同步）

- 两份 EFI 的 Wi-Fi kext 都换到 **2.4.0 `_FIX29_20261101`**：`EFI-Sequoia/` 用 `AirportItlwm-Sequoia-BE200`，`EFI-Tahoe/` 用 `AirportItlwm-Tahoe-BE200`。
- **6 GHz SSID**：从 Multiple BSSID 元素的 profile 中解析各 BSS 的名字并逐条发布，BSSID 优先取 RNR 声明的地址；此前 6 GHz 网络始终没有名字。
- SSID 解析分六种状态记录（正常/隐藏/全零/超长/无元素/截断）；每条 profile 使用自己的 IE、RSN 与能力字段。
- **6 GHz 关联**在 RSNE 里强制置 MFPC/MFPR（802.11ax 要求）。
- 扫描：完成通知按批次归属判定；接收计数前移；FCS 与 IE 长度一次性计算；新增 CI 主机测试。
- 继承 Fix26–Fix28：端口授权、换网一次切换、6 GHz 监管重读、WPA3/PMF 装钥失败上报、Fast Lane、保护性解除关联帧、默认关省电。
- 同步更新 README（Wi-Fi 段/状态表/更新记录）、`docs/EFI-DETAILS.md`、`THIRD-PARTY.md`、`README-macOS26-Tahoe.md`。

---

## 2026-11-06 — 记录 NullMoth 2.7.2 与声卡的冲突

- 升级 NVIDIA 驱动到 **2.7.2** 后，安装器会往 `/Library/Extensions` 放入 **`NMXAudio.kext`**，顶掉 `SimpleHDA` 提供的 HDA 路径。
- 症状：**音量开到最大爆音**；**`AW88399Driver` 不生效、外放声音明显变小**。
- 处理（终端执行后重启）：`sudo rm -rf /Library/Extensions/NMXAudio.kext && sudo kmutil install --update-all`。
- 该操作只影响音频 kext，NVIDIA 的 `NVRM` / `NVAccel` / `NVRMFB` / `NVRMAGDC` 不受影响。
- 同步更新 README（第 3.2 声卡 + 第 10 NVIDIA + 更新记录）、`docs/TROUBLESHOOTING.md`（新增 2.4）、`docs/INSTALL.md`、`docs/AUDIO-AW88399.md`。
- 补充：不删 kext 的替代做法——`NMXAudio`/`NMHDA` 是 Lilu 插件（`com.nullmoth.NMHDA`），源码定义 `bootargOff = "-nmhdaoff"`，在 `boot-args` 加该参数或在 `Kernel>Block` 里屏蔽即可（代价：NVIDIA HDMI/DP 音频同时关闭）。来源：<https://github.com/nullmoth/nvidia-macos-driver>（`kexts/NMHDA/nmhda.cpp`）。

---

## 2026-11-06 — `EFI-Tahoe` 默认加 `-nmhdaoff`，保留 SimpleHDA / AW88399 外放

- NullMoth 2.7.2 在 macOS 26 上会安装 `NMXAudio.kext`（FreeBSD `snd_hda` 的 XNU 移植），顶掉 `SimpleHDA` 的 HDA 路径，导致最大音量爆音、`AW88399Driver` 不生效（外放很小）。
- ~~`EFI-Tahoe/` 的 `boot-args` 末尾追加 `-nmhdaoff`~~ **（已撤销，见 2026-11-06 更正）**：该参数只关 `NMHDA`，对 `NMXAudio.kext` 无效。
- 影响：**ALC287 + 双 AW88399（layout 13 共享 DAC）外放/耳机正常**；**NVIDIA HDMI/DP 音频不可用**；显卡、亮度、Wi-Fi、蓝牙不受影响。
- `EFI-Sequoia/` 不加该参数（macOS 15 自带 AppleHDA，加了只会丢 HDMI 音频）。
- 同步：README 第 3.2 / 第 7 / 更新记录、`README-macOS26-Tahoe.md`、`docs/EFI-DETAILS.md`、`docs/TROUBLESHOOTING.md`。

---

## 2026-11-06（更正） — `-nmhdaoff` 对 `NMXAudio.kext` 无效，已从 EFI 移除

- 实测：`EFI-Tahoe` 加了 `-nmhdaoff` 后重启，声音依旧不正常；只有执行 `sudo rm -rf /Library/Extensions/NMXAudio.kext && sudo kmutil install --update-all` 并重启才恢复。
- 原因：`-nmhdaoff` 是 `NMHDA`（Lilu 插件，补 NVIDIA HDA 设备 ID）的开关；`NMXAudio.kext` 是 FreeBSD `snd_hda` 在 XNU 上的移植，不是 Lilu 插件，不解析 Lilu 启动参数。
- 已把 `-nmhdaoff` 从 `EFI-Tahoe/` 的 `boot-args` 移除；`NMHDA.kext` 保持启用（NVIDIA HDMI/DP 音频可用）。
- 26 上恢复外放的可靠做法：删除 `NMXAudio.kext` 并重建内核缓存；EFI 侧若要尝试，只能用 `Kernel>Block` 按其 bundle id 屏蔽（需实测）。
- 文档同步：README 第 3.2/第 7/更新记录、`README-macOS26-Tahoe.md`、`docs/EFI-DETAILS.md`、`docs/TROUBLESHOOTING.md`。

---

## 2026-11-09 — 拆出 83WW 专用 EFI（`EFI-Tahoe-83WW/`）

- 实测确认 **BIOS 版本决定 `PC02` 子树内容**：78WW 的 `If (PCHA)` 块里还包着 `UBTC`/`UCM`/`UCH`/`UBST`/`DGPB`/`DGPS`，拆开后 `_INI` 找不到 `UBSC`（Region）等依赖 → `AE_NOT_FOUND` 连锁 → **开不了机**（78WW + 83WW 配方，2026-11-09 实测）。
- **方案来源**：BIOS 83WW 的修复方案（两条 PC02 补丁、`APIC-CPU24` 替换、`TXHC` 5 口映射）由 [**Ersiter**](https://github.com/Ersiter) 提供，本仓库在其基础上整理（去掉核显部分、保留蓝牙 A2DP 等）。
- 新增目录 `EFI-Tahoe-83WW/EFI`（macOS 26 + 83WW）：**无 `DSDT.aml`**、`ACPI>Delete` 856 字节 APIC、加 `APIC-CPU24.aml`、两条 PC02 补丁（`a04e2f92…` / `a08e7716…`）、`TXHC` 5 口、boot-args 追加 `TSC_sync_margin=0`。
- 该变体以一份**已在 83WW 实测可用**的同机型 EFI 为参考，但**去掉了核显部分**（`XeGfxIntelFB`、`SSDT-DGPU-HYB`、`-nmintelfboff` 等），保留本仓库的蓝牙 A2DP、`Kernel>Block`、`NullMothSafe` 工具、`MacBookPro16,2`。
- **2026-11-09 在 83WW 上实测通过**：正常进桌面，内建触控板与雷电口 USB 3.2 均正常（验证用的 EFI 与仓库 `EFI-Tahoe-83WW/EFI` 逐字节一致，仅 `config.plist` 多一条 DSDT 禁用的占位条目）。
- `EFI-Tahoe/`（78WW）与 `EFI-Sequoia/`（78WW）保持不变。
- 新增 `docs/BIOS-VERSIONS.md`（对照、原理、历史尝试、切换与回滚）；同步 README（顶部/§4/§5/§6/更新记录/文档索引）、`docs/INSTALL.md`、`docs/EFI-DETAILS.md`（7.1 节）、`docs/TROUBLESHOOTING.md`（1.0 节）、`README-macOS26-Tahoe.md`。

---

## 2026-11-09 — 三份 EFI 默认去掉 `-v`（静默启动）

- 实测：同一份 83WW EFI 只去掉 `-v`、其余不变，**开机明显变快** —— verbose 阶段要把每条日志逐行画到屏幕上，本身非常耗时。
- `EFI-Sequoia/`、`EFI-Tahoe/`、`EFI-Tahoe-83WW/` 三份的 `boot-args` 均移除 `-v`；其余参数（`keepsyms=1`、`-vi2c-force-polling`、`-ibtcompatbeta`、`gfxrst=4`、`nvfb*`、`alcid/alcverbs`、`nvrmacpibl`、`itlwm_he`、`-btlfxa2dpcheck`、`TSC_sync_margin=0`）不变。
- 排错需要看最后一行时，临时把 `-v` 加回即可。
- 文档同步：README §7（说明 + 参数表）、更新记录、`docs/EFI-DETAILS.md` §6、`docs/TROUBLESHOOTING.md` §1.2。

---

## 2026-11-09 — Wi-Fi 升到 `_FIX31_20261109`（三份 EFI 同步）

- 三份 EFI 的 Wi-Fi kext 全部换到 **2.4.0 `_FIX31_20261109`**：`EFI-Sequoia/` 用 `AirportItlwm-Sequoia-BE200`（19,237,688 B），`EFI-Tahoe/` 与 `EFI-Tahoe-83WW/` 用 `AirportItlwm-Tahoe-BE200`（19,239,984 B）。
- **Wi-Fi 7 MLO**：加入开启 MLO 的路由器不再在认证前崩固件；加入 MLD 时索取全部 link（含重连后）；6 GHz 的 WPA3-only link 可与同路由器的 WPA2/WPA3 link 并用。
- **WPA2/WPA3 过渡网络**：同时提供 SHA256-PSK 的网络也接受普通 WPA2-PSK。
- **修掉 Fix30 的 5 GHz 高负载掉线**：A-MSDU 发送方式改为固件期望的形式，不再触发固件错误与复位。
- 保留 Fix30（A-MSDU 聚合、320 MHz 主信道、TID-to-link）与 Fix29（6 GHz SSID/Multiple-BSSID）。
- `itlwm_he=1` 不变；WPA3 仍默认 H2E-only；EHT/MLO 在 26 上仍属实验性。
- 文档：README（Wi-Fi 段 / 状态表 / 更新记录）、`docs/EFI-DETAILS.md`、`THIRD-PARTY.md`、`README-macOS26-Tahoe.md`。
