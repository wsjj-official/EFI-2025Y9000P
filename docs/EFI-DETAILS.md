# EFI 细节

本文记录仓库两份 EFI 的目录、ACPI、Kext、`config.plist` 各段、Quirks 和启动参数。配置以 83F5 实机验证过的版本为准。

> **两份 EFI（2026-10-31 起）**
>
> | 目录 | 目标系统 | 差异 |
> | --- | --- | --- |
> | `EFI-Sequoia-78WW/` | macOS 15 | BE200 使用 2027-01-01 Community Debug `_20270101-b3ae4406c` + BlueToolFixup 2.9.0 Release；默认 `-itlawdl -itlawdlcoex`；Wi-Fi 要求 15.4+。IntelBTPatcher 已禁用。 |
> | `EFI-Sequoia-83WW/` | macOS 15 | BE200 使用 2027-01-01 Community Debug `_20270101-b3ae4406c` + BlueToolFixup 2.9.0 Release；默认 `-itlawdl -itlawdlcoex`；IntelBTPatcher 已禁用。 |
> | `EFI-Tahoe-78WW/` | macOS 26 | BE200 使用 2027-01-01 Community Debug `_20270101-100ccfd1b` + BlueToolFixup 2.9.0 Release；默认 `-itlawdl -itlawdlcoex`；Wi-Fi 要求 26.4+。IntelBTPatcher 已禁用。 |
> | `EFI-Tahoe-83WW/` | macOS 26 | BE200 使用 2027-01-01 Community Debug `_20270101-100ccfd1b` + BlueToolFixup 2.9.0 Release；默认 `-itlawdl -itlawdlcoex`；IntelBTPatcher 已禁用。 |
>
> 其余（ACPI 10 张表、Booter、DeviceProperties、PlatformInfo、USB 图）两份**完全一致**。
> 文末「启动参数」一节同时列出两份的取值。

---

## 1. 版本与文件

| 项目 | 值 |
| --- | --- |
| EFI 版本 | v1.0 |
| 导出日期 | 2026-10-27 |
| OpenCore | **1.0.8**；`OpenCore.efi` 内的版本宏被替换成 `REL-XXX-YYYY-MM-DD`，不能用 `strings` 判断版本 |
| `OpenCore.efi` | 612 KB |
| `BOOTx64.efi` | 24 KB |
| `config.plist` | XML，约 44 KB |
| `Resources` | 103 个文件，OpenCanopy 图标/字体/语音 |
| 架构 | x86_64 |
| 目标系统 | macOS 15 Sequoia（实测 15.8 / 24H23） |

> 这个 EFI 的 OpenCore 来自 NullMoth 相关工具链，`OpenCore.efi` 内的版本宏被替换成 `REL-XXX-YYYY-MM-DD`，因此不能用 `strings` 读出官方版本号。升级 OpenCore 时不要直接替换单个 `OpenCore.efi`，要按 OpenCorePkg 的升级流程同时更新 `BOOTx64.efi`、`Drivers` 和 `config.plist` 结构。

---

## 2. 目录结构

```text
EFI/
├── BOOT/
│   └── BOOTx64.efi
└── OC/
    ├── ACPI/
    │   ├── DSDT.aml
    │   ├── SSDT-EC.aml
    │   ├── SSDT-GPI0.aml
    │   ├── SSDT-HPET.aml
    │   ├── SSDT-PLUG-ALT.aml
    │   ├── SSDT-PS2K-HID.aml
    │   ├── SSDT-RTCAWAC.aml
    │   ├── SSDT-SBUS-MCHC.aml
    │   ├── SSDT-USBX.aml
    │   └── SSDT-XOSI.aml
    ├── Drivers/
    │   ├── HfsPlus.efi
    │   ├── OpenCanopy.efi
    │   ├── OpenRuntime.efi
    │   └── ResetNvramEntry.efi
    ├── Kexts/
    │   ├── AirportItlwm.kext
    │   ├── AMFIPass.kext
    │   ├── AppleALC.kext
    │   ├── AppleIGC.kext
    │   ├── AppleMCEReporterDisabler.kext
    │   ├── AW88399Driver.kext
    │   ├── BlueToolFixup.kext
    │   ├── BrightnessKeys.kext
    │   ├── CpuTopologyRebuild.kext
    │   ├── CpuTscSync.kext
    │   ├── ECM-Override.kext
    │   ├── HoRNDIS.kext
    │   ├── IntelBluetoothFirmware.kext
    │   ├── IntelBTPatcher.kext
    │   ├── Lilu.kext
    │   ├── NVMeFix.kext
    │   ├── RestrictEvents.kext
    │   ├── SMCBatteryManager.kext
    │   ├── SMCProcessor.kext
    │   ├── SMCSuperIO.kext
    │   ├── USBToolBox.kext
    │   ├── UTBMap.kext
    │   ├── VirtualSMC.kext
    │   ├── VoodooI2C.kext
    │   ├── VoodooI2CHID.kext
    │   ├── VoodooPS2Controller.kext
    │   ├── WhateverGreen.kext
    │   └── YogaSMC.kext
    ├── Logs/                    # 空目录，OpenCore 运行时写入
    ├── Resources/
    │   ├── Audio/
    │   ├── Font/
    │   ├── Image/
    │   └── Label/
    ├── Tools/
    │   └── NullMothSafe.efi
    ├── config.plist
    └── OpenCore.efi
```

---

## 3. ACPI

### 3.1 加载的表

`ACPI > Add` 顺序如下，全部启用：

| 顺序 | 文件 | 作用 |
| --- | --- | --- |
| 1 | `DSDT.aml` | 本机整机 DSDT 补丁表（约 671 KB） |
| 2 | `SSDT-HPET.aml` | HPET 中断资源修复 |
| 3 | `SSDT-EC.aml` | 伪造 EC，配合 AppleACPIEC |
| 4 | `SSDT-USBX.aml` | USB 供电属性（USBX） |
| 5 | `SSDT-PLUG-ALT.aml` | CPU 电源管理 / plugin-type |
| 6 | `SSDT-RTCAWAC.aml` | RTC / AWAC 修复 |
| 7 | `SSDT-XOSI.aml` | `_OSI` → `XOSI` 的配套表 |
| 8 | `SSDT-SBUS-MCHC.aml` | SMBus / MCHC 设备 |
| 9 | `SSDT-GPI0.aml` | 触摸板 GPIO 中断 |
| 10 | `SSDT-PS2K-HID.aml` | PS2 键盘 `_HID` 修复的配套表 |

### 3.2 ACPI 删除

| 表 | 动作 | 原因 |
| --- | --- | --- |
| `DMAR` | `All = true` 删除 | Core Ultra 平台保留 VT-d DMAR 时，内核交接阶段可能卡住 |

### 3.3 ACPI 补丁

| 注释 | 查找 → 替换 | 作用 |
| --- | --- | --- |
| GPI0 _STA to XSTA Rename | `_STA` → `XSTA` | 让 SSDT-GPI0 接管触摸板 GPIO |
| Remove conditional ACPI scope declaration | `A0 00 00 00 92 93 50 43 48 41 00` → `A3...` | 去掉条件 ACPI scope，避免设备不枚举 |
| _OSI to XOSI rename - requires SSDT-XOSI.aml | `_OSI` → `XOSI` | 配合 SSDT-XOSI 模拟 Windows |
| HPET _STA to XSTA Rename | `_STA` → `XSTA` | HPET 由 SSDT-HPET 接管 |
| HPET _CRS to XCRS Rename | `_CRS` → `XCRS` | HPET 资源由 SSDT-HPET 提供 |
| IPIC IRQ 2 Patch | `22 04 00 79 00` → `22 00 00 79 00` | 修 IPIC 中断 |
| RTC IRQ 8 Patch | `22 00 01 79 00` → `22 00 00 79 00` | 修 RTC 中断 |
| TIMR IRQ 0 Patch | `22 01 00 79 00` → `22 00 00 79 00` | 修 TIMR 中断 |
| PS2K _HID to XHID Rename (with SSDT-PS2K-HID) | `PS2K ... _HID` → `XHID` | 让 VoodooPS2 接管键盘 |

> `DSDT.aml` 是整机补丁表，同型号 83F5 可复用；升级 BIOS 后建议重新提取并比对，不要盲目覆盖。
> 本节仅针对 78WW。83WW 需选择对应的 [BIOS 配置](BIOS-VERSIONS.md)，Tahoe 还需核实原厂 APIC 长度。

---

## 4. Kext

### 4.1 列表与版本

| Kext | Bundle ID | 版本 | 作用 |
| --- | --- | --- | --- |
| Lilu | `as.vit9696.Lilu` | 1.7.3 | 内核补丁加载器 |
| VirtualSMC | `as.vit9696.VirtualSMC` | 1.3.9 | SMC 模拟 |
| SMCBatteryManager | `ru.usrsse2.SMCBatteryManager` | 1.3.9 | 电池 |
| SMCProcessor | `as.vit9696.SMCProcessor` | 1.3.9 | CPU 传感器 |
| SMCSuperIO | `ru.joedm.SMCSuperIO` | 1.3.9 | 风扇/IO 传感器 |
| AppleALC | `as.vit9696.AppleALC` | 1.9.8（共享 DAC 分支） | ALC287 布局 + 共享 DAC02 |
| AW88399Driver | `org.codex.AW88399Driver` | 0.2 | 双 AW88399 功放 |
| VoodooI2C | `com.alexandred.VoodooI2C` | 2.9.1 **修复版 `319796d7…`**（149,176 B，最新源码 + dual-resource 补丁重编）；**四份 EFI 相同**（2026-12-19 起，见 README §3.8） | I2C 控制器 / 设备 nub；对 SPKR 发布 0x34/0x35 两个 nub |
| VoodooI2CServices | `com.alexandred.VoodooI2CServices` | 1 | VoodooI2C 服务 |
| VoodooGPIO | `org.coolstar.VoodooGPIO` | `05f058ee…`（385,040 B，含 `VoodooGPIOMeteorPointS` 中断）；四份 EFI 相同（2026-12-19 起） | GPIO |
| VoodooInput | `me.kishorprins.VoodooInput` | 1.1.7 | 触摸板输入抽象 |
| VoodooI2CHID | `com.alexandred.VoodooI2CHID` | 1（`af6d3352…`，219,408 B，带 `InputSource`/`InterruptResetStatus`）；四份 EFI 相同（2026-12-19 起） | I2C HID 触摸板（GPIO 中断） |
| VoodooPS2Controller | `as.acidanthera.voodoo.driver.PS2Controller` | 2.3.8 | PS2 键盘/鼠标 |
| AirportItlwm（Sequoia） | `com.zxystd.AirportItlwm` | 2.4.0：四份中 Sequoia 两份均为 **2027-01-01 Community Debug `_20270101-b3ae4406c`**（27,997,472 B，`cee6208f…`） | `MinKernel 24.4.0`；带 AWDL（iPhone→Mac）；**四份均默认 `-itlawdlcoex`** |
| AirportItlwm（Tahoe） | `com.zxystd.AirportItlwm` | 2.4.0：四份中 Tahoe 两份均为 **2027-01-01 Community Debug `_20270101-100ccfd1b`**（28,076,392 B，`a3c346c8…`） | Tahoe 版（IO80211 / Skywalk），隔空投送仅 iPhone→Mac；`MinKernel 25.4.0`；**四份均默认 `-itlawdlcoex`**；即 2027-01-01 测试机所用构建 |
| LNLUSB4 | `io.github.megabook.LNLUSB4` | 0.7.2（Arrow Lake-HX 移植，`e1c7f1bc…`，137,384 B） | 雷电 4 / USB4 SW CM：`IOPCIMatch` 含 `0x7ec28086`，TRP 映射 `0x7ec4/0x7ec5`；四份 EFI 都已装入（83WW 实测，78WW 未测），`MinKernel 24.0.0`（15）/ `25.0.0`（26）；`-lnlusb4_off` 可关 |
| SimpleHDA / NMHDA | `cn.laobamac.SimpleHDA` / `com.nullmoth.NMHDA` | 1.0.0 | 仅 `EFI-Tahoe-78WW/`：macOS 26 移除了 AppleHDA，靠它们把 HDA 驱动找回来 |
| IntelBluetoothFirmware / IntelBTPatcher | `com.zxystd.*` | 2.5.0（15）/ 2.5.1 + `-BE200-25x`（26） | 蓝牙；26 用 BE200 专用 patcher，需 `-ibtcompatbeta` |
| IntelBluetoothFirmware | `com.zxystd.IntelBluetoothFirmware` | 2.5.0 | Intel 蓝牙固件 |
| IntelBTPatcher | `com.zxystd.IntelBTPatcher` | 2.5.0 | 蓝牙补丁 |
| BlueToolFixup | `as.acidanthera.BlueToolFixup` | **四份均为 BlueToolFixup 2.9.0 Release**（`9517a0b4…`，115,848 B，2027-01-01 配套包；各系统配自己的 Info.plist） | 蓝牙 A2DP 快连门控修复；需 `-btlfxa2dpcheck`；需先加载 Lilu、保留 Intel 蓝牙固件。2027-01-01 换入（原 2.9.0 Debug 150,144 B 已替换） |
| WhateverGreen | `as.vit9696.WhateverGreen` | 1.7.2 | 显卡补丁/背光 |
| AppleIGC | `com.sxx.AppleIGC` | 1.9d2 | Intel 有线网卡 |
| AppleMCEReporterDisabler | `org.xlnc.disabler.MCEReporter` | 1.2 | 禁用 MCE reporter |
| NVMeFix | `org.acidanthera.NVMeFix` | 1.1.4 | NVMe 电源/兼容 |
| RestrictEvents | `as.vit9696.RestrictEvents` | 1.1.7 | 屏蔽不必要的事件/OTA 限制 |
| BrightnessKeys | `as.acidanthera.BrightnessKeys` | 1.0.4 | 亮度快捷键 |
| CpuTscSync | `org.lvs1974.driver.CpuTscSync` | 1.1.3 | TSC 同步 |
| YogaSMC | `org.zhen.YogaSMC` | 1.5.3 | Legion 电源/风扇/功能键 |
| USBToolBox | `com.dhinakg.USBToolBox.kext` | 1.2.0 | USB 映射工具 |
| UTBMap | `com.dhinakg.USBToolBox.map` | 1.1 | 本机 USB 端口映射 |
| AMFIPass | `com.dhinakg.AMFIPass` | 1.4.1 | AMFI 放行 |
| HoRNDIS | `com.joshuawise.kexts.HoRNDIS` | 9.2 | USB 网络共享 |
| ECM-Override | `com.dortania.ECM-Override` | 9.9.9 | USB CDC ECM |
| CpuTopologyRebuild | `org.b00t0x.CpuTopologyRebuild` | 2.0.2 | 大小核拓扑（2026-11-21 起四份 EFI 都启用） |

### 4.2 `Kernel > Add` 顺序

顺序与 `config.plist` 一致；依赖在前：

```text
 1 Lilu
 2 AMFIPass
 3 VirtualSMC
 4 AppleALC
 5 AppleIGC
 6 AppleMCEReporterDisabler
 7 BlueToolFixup
 8 BrightnessKeys
 9 CpuTopologyRebuild
10 IntelBTPatcher              (Enabled = false，15 的两份)
11 IntelBluetoothFirmware
12 NVMeFix
13 RestrictEvents
14 CpuTscSync
15 SMCBatteryManager
16 SMCProcessor
17 SMCSuperIO
18 USBToolBox
19 UTBMap
20 VoodooI2CServices
21 VoodooGPIO
22 AirportItlwm（尝鲜版）
23 VoodooI2C
24 VoodooInput
25 VoodooI2CHID
26 VoodooPS2Controller
27 VoodooPS2 VoodooInput         (Enabled = false)
28 VoodooPS2Keyboard
29 VoodooPS2Mouse                (Enabled = false)
30 VoodooPS2Trackpad             (Enabled = false)
31 WhateverGreen
32 YogaSMC
33 HoRNDIS
34 ECM-Override
35 AW88399Driver
```

说明：

- `AW88399Driver` 放在最后，但依赖的 `VoodooI2CServices` / `VoodooGPIO` / `VoodooI2C` 都在前面；OpenCore 在启动匹配阶段统一解析，位置不影响匹配。
- `CpuTopologyRebuild` 自 2026-11-21 起在四份 EFI 里**都启用**（此前 26 的两份是关闭的）；它把 P 核当主核、E 核当超线程，配合 `ProvideCurrentCpuInfo = true` 使用。若发现跑分或虚拟机表现异常，关掉它即可回到原样。
- 只保留一个 `VoodooInput`：`VoodooPS2Controller` 内的那份禁用，使用 `VoodooI2C` 插件里的 1.1.7。
- `MinKernel` / `MaxKernel` 只对以下项设了限制：
  - `AMFIPass`：`MinKernel 20.0.0`
  - `BlueToolFixup`：`MinKernel 19.0.0`（15 的两份为 Eric 20261206 构建；26 为 FixA2DP 补丁版）；15 的两份同时**禁用 `IntelBTPatcher`**
  - `NVMeFix`：`MinKernel 18.0.0`
  - `AirportItlwm` 为 x86_64，Sequoia 使用 24.4.0–24.99.99，Tahoe 使用 25.4.0–25.99.99。
  - `HoRNDIS`：`MinKernel 20.0.0`
  - `ECM-Override`：`MinKernel 23.0.0`，`Arch x86_64`
  - `AW88399Driver`：`MinKernel 24.0.0`，`MaxKernel 24.99.99`

### 4.3 `Kernel > Block`

| Identifier | Strategy | 原因 |
| --- | --- | --- |
| `com.apple.driver.AppleEthernetRL` | Exclude | 避免与 AppleIGC/板载网卡驱动冲突 |

### 4.4 `Kernel > Emulate`

| 键 | 值 | 说明 |
| --- | --- | --- |
| `Cpuid1Data` | `55 06 0A 00 ...`（CPUID `0x000A0655`） | Arrow Lake CPUID 伪装，配合 `ProvideCurrentCpuInfo` |
| `Cpuid1Mask` | `FF FF FF FF 00...` | 只覆盖前 4 字节 |
| `DummyPowerManagement` | `false` | 使用 XCPM |
| `MinKernel` / `MaxKernel` | 空 | 全版本 |

---

## 5. `config.plist` 各段

### 5.1 `ACPI`

见第 3 节。`Add` 10 张表，`Delete` 1 条（DMAR），`Patch` 9 条。

### 5.2 `Booter`

`MmioWhitelist` 1 条：

| Address | Comment | Enabled |
| --- | --- | --- |
| `0xFF000000` | Preserve runtime MMIO 0xFF000000 | true |

启用的 Quirks：

| Quirk | 值 | 说明 |
| --- | --- | --- |
| `AllowRelocationBlock` | true | 允许重定位 block |
| `AvoidRuntimeDefrag` | true | 避免 runtime defrag |
| `DevirtualiseMmio` | true | MMIO 虚拟化处理 |
| `EnableSafeModeSlide` | true | 安全模式 slide |
| `FixupAppleEfiImages` | true | 修复 Apple EFI 镜像 |
| `ProtectUefiServices` | true | 保护 UEFI 服务 |
| `ProvideCustomSlide` | true | 自定义 slide |
| `RebuildAppleMemoryMap` | true | 重建内存映射 |
| `SetupVirtualMap` | true | 建立虚拟映射 |
| `SyncRuntimePermissions` | true | 同步 runtime 权限 |
| `ResizeAppleGpuBars` | 0 | 关闭 Apple GPU BAR 调整 |

其余多为默认关闭，例如 `DisableVariableWrite`、`DiscardHibernateMap`、`EnableWriteUnprotector`、`ProtectMemoryRegions`、`ProtectSecureBoot`、`SignalAppleOS`。

### 5.3 `DeviceProperties`

| 路径 | 属性 | 值 | 作用 |
| --- | --- | --- | --- |
| `PciRoot(0x0)/Pci(0x2,0x0)` | `disable-gpu` | `true` | 禁用 Arrow Lake 核显（macOS 无驱动） |
| `PciRoot(0x0)/Pci(0x6,0x0)/Pci(0x0,0x0)` | `acpi-wake-type` | `1` | 独显唤醒类型 |
| `PciRoot(0x2)/Pci(0x1f,0x3)` | `layout-id` | `0D 00 00 00` | AppleALC layout 13 |
| `PciRoot(0x2)/Pci(0x1f,0x3)` | `alc-layout-id` | `0D 00 00 00` | 共享 DAC 守卫读取的 layout 13 |
| `PciRoot(0x80)/Pci(0x1f,0x3)` | `layout-id` | `0D 00 00 00` | 兼容旧路径的同值 |
| `PciRoot(0x80)/Pci(0x1f,0x3)` | `alc-layout-id` | `0D 00 00 00` | 兼容旧路径的同值 |

> 两个 HDEF 路径是刻意保留的：本机 ACPI 的 HDEF 在 `_SB.PC02` 下，正确路径是 `PciRoot(0x2)`；旧配置使用 `PciRoot(0x80)` 也能生效。两条都写 4 字节 `0D 00 00 00`，避免不同 OpenCore 解析差异导致 layout 丢失。

### 5.4 `Kernel`

- `Add`：35 项，见 4.2
- `Block`：1 项，见 4.3
- `Emulate`：见 4.4
- `Patch`：0
- `Force`：0
- `Quirks`：

| Quirk | 值 | 说明 |
| --- | --- | --- |
| `AppleXcpmCfgLock` | true | 绕过 CFG Lock |
| `AppleXcpmForceBoost` | true | 强制 XCPM 睿频 |
| `CustomSMBIOSGuid` | true | 配合 `UpdateSMBIOSMode=Custom` |
| `DisableIoMapper` | true | 关闭 IOMMU 映射 |
| `DisableLinkeditJettison` | true | 保留 linkedit，Lilu 需要 |
| `PanicNoKextDump` | true | panic 时不 dump kext |
| `PowerTimeoutKernelPanic` | true | 电源超时不 panic |
| `ProvideCurrentCpuInfo` | true | 提供当前 CPU 信息 |
| `XhciPortLimit` | 两份 83WW 为 false，两份 78WW 为 true | [83WW 14 口映射](BIOS-VERSIONS.md#usb14)在 XHCI 和 XHC2 各保留 14 项（Tahoe 已实测，Sequoia 同配置待 15 实机验证）；两份 78WW 各保留 24 项。 |
| `SetApfsTrimTimeout` | -1 | 默认 TRIM 行为 |

### 5.5 `Misc`

#### Boot

| 键 | 值 |
| --- | --- |
| `PickerMode` | `External`（OpenCanopy） |
| `PickerAttributes` | `17`（0x11） |
| `PickerVariant` | `Auto` |
| `ShowPicker` | true |
| `Timeout` | 5 |
| `HideAuxiliary` | false |
| `LauncherOption` | `Disabled` |
| `PollAppleHotKeys` | false |
| `TakeoffDelay` | 0 |
| `HibernateMode` | `None` |
| `HibernateSkipsPicker` | false |

#### Security

| 键 | 值 |
| --- | --- |
| `ScanPolicy` | 0（允许所有文件系统/设备） |
| `SecureBootModel` | `Disabled` |
| `Vault` | `Optional` |
| `DmgLoading` | `Signed` |
| `BlacklistAppleUpdate` | true |
| `AllowSetDefault` | true |
| `ExposeSensitiveData` | 7 |
| `ApECID` | 0 |
| `EnablePassword` | false |

#### Debug

| 键 | 值 |
| --- | --- |
| `Target` | 3（控制台 + 文件日志） |
| `AppleDebug` | true |
| `ApplePanic` | true |
| `DisableWatchDog` | true |
| `DisplayDelay` | 0 |
| `DisplayLevel` | `0x80000002` |
| `LogModules` | `*` |
| `SysReport` | false |

#### Tools

| 名称 | Path | Arguments | 作用 |
| --- | --- | --- | --- |
| `1401: Remove NVIDIA driver` | `NullMothSafe.efi` | 空 | 下次启动移除 NVIDIA 驱动 |
| `1401: Start once without NVIDIA driver` | `NullMothSafe.efi` | `once` | 本次启动不加载 NVIDIA 驱动 |

### 5.6 `NVRAM`

`Add` 中的主要变量：

| GUID | 键 | 值 |
| --- | --- | --- |
| `7C436110-AB2A-4BBB-A880-FE41995C9F82` | `boot-args` | 见第 7 节 |
| 同上 | `csr-active-config` | `43 0A 00 00`（0x0A43） |
| 同上 | `SystemAudioVolume` | `46` |
| 同上 | `prev-lang:kbd` | 空 |
| 同上 | `run-efi-updater` | `No` |
| 同上 | `bluetoothExternalDongleFailed` | `00` |
| 同上 | `bluetoothInternalControllerInfo` | 全零 |
| `4D1FDA02-38C7-4A6A-9CC6-4BCCA8B30102` | `revcpu` | `1` |
| 同上 | `revcpuname` | `Intel(R) Core(TM) Ultra 9 275HX` |
| 同上 | `revpatch` | `sbvmm,cpuname` |
| 同上 | `rtc-blacklist` | 空 |
| `4D1EDE05-38C7-4A6A-9CC6-4BCCA8B38C14` | `DefaultBackgroundColor` | `00 00 00 00` |

`csr-active-config = 0x0A43` 表示部分关闭 SIP，允许未签名 kext / 文件系统访问；这是 NullMoth 和注入 kext 所需。不要随意改成 `0x00`。

### 5.7 `PlatformInfo`

| 键 | 值 |
| --- | --- |
| `Automatic` | true |
| `UpdateSMBIOS` | true |
| `UpdateSMBIOSMode` | `Custom` |
| `UpdateNVRAM` | true |
| `UpdateDataHub` | true |
| `UseRawUuidEncoding` | false |
| `SystemProductName` | `MacBookPro16,2` |
| `ProcessorType` | `3841`（0xF01） |
| `SpoofVendor` | true |
| `AdviseFeatures` | false |
| `MaxBIOSVersion` | false |
| `SystemMemoryStatus` | `Auto` |
| `SystemSerialNumber` | **已清空，需自行生成** |
| `MLB` | **已清空，需自行生成** |
| `SystemUUID` | **已清空，需自行生成** |
| `ROM` | **6 字节零，需替换为网卡 MAC** |

### 5.8 `UEFI`

#### Drivers

| 文件 | Enabled | LoadEarly |
| --- | --- | --- |
| `HfsPlus.efi` | true | false |
| `OpenRuntime.efi` | true | false |
| `ResetNvramEntry.efi` | true | false |
| `OpenCanopy.efi` | true | false |

#### APFS

| 键 | 值 |
| --- | --- |
| `EnableJumpstart` | true |
| `GlobalConnect` | false |
| `HideVerbose` | true |
| `JumpstartHotPlug` | false |
| `MinDate` | -1 |
| `MinVersion` | -1 |

#### Audio

| 键 | 值 |
| --- | --- |
| `AudioSupport` | false |
| `AudioDevice` | `PciRoot(0x0)/Pci(0x1b,0x0)` |
| `AudioOutMask` | 1 |
| `AudioCodec` | 0 |
| `PlayChime` | `Auto` |
| `DisconnectHda` | false |
| `MaximumGain` | -15 |
| `MinimumAssistGain` | -30 |
| `MinimumAudibleGain` | -55 |

> OpenCore 启动提示音是关闭的；系统内的声音由 AppleHDA + AppleALC + AW88399 负责。

#### Output / Input

| 段 | 键 | 值 |
| --- | --- | --- |
| Output | `Resolution` | `Max` |
| Output | `TextRenderer` | `BuiltinGraphics` |
| Output | `ProvideConsoleGop` | true |
| Output | `DirectGopRendering` | false |
| Output | `UIScale` | 0（自动） |
| Input | `KeySupport` | true |
| Input | `KeySupportMode` | `Auto` |
| Input | `TimerResolution` | 50000 |
| Input | `KeyForgetThreshold` | 5 |

#### ProtocolOverrides

| 键 | 值 |
| --- | --- |
| `AppleDebugLog` | true |
| `FirmwareVolume` | true |
| 其余 | false |

#### Quirks

| Quirk | 值 |
| --- | --- |
| `ReleaseUsbOwnership` | true |
| `RequestBootVarRouting` | true |
| `ResizeGpuBars` | -1 |
| `TscSyncTimeout` | 0 |
| `ExitBootServicesDelay` | 0 |
| `EnableVmx` | false |
| `DisableSecurityPolicy` | false |
| `IgnoreInvalidFlexRatio` | false |
| 其余 | false |

---

## 6. 启动参数逐项

**`EFI-Sequoia-78WW/`（macOS 15）**

```text
keepsyms=1 nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsnosmooth
amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0
alcid=13 alcverbs=1 nvrmacpibl=1 itlwm_he=1 -btlfxa2dpcheck
```

**`EFI-Tahoe-78WW/`（macOS 26）**

```text
keepsyms=1 -ibtcompatbeta gfxrst=4
nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsnosmooth
amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0
alcid=13 alcverbs=1 nvrmacpibl=1 -btlfxa2dpcheck -itlawdl TSC_sync_margin=0 -vgpio-mtp-allow-irq
```

> **2026-12-30 起**：四份 EFI（Sequoia/Tahoe × 78WW/83WW）的 `config.plist`（Sequoia-83WW 还包括 `config-with-driver.plist`）在以上各自系统的参数基础上默认启用 `-itlawdlcoex`（与 `-itlawdl` 同时）。本节其余内容为历史基线，实际 boot-args 以各 profile 的 `config.plist` 为准。

| 参数 | 作用 | 能否去掉 |
| --- | --- | --- |
| `-v` | verbose 启动 | **默认已去掉**（2026-11-09，去掉后开机明显变快）；排错时临时加回 |
| `keepsyms=1` | panic 保留符号 | 建议保留 |
| `-vgpio-mtp-allow-irq` | 四份 EFI：VoodooGPIO 走 GPIO 中断（2026-12-19 起） | 临时停用中断时去掉它并加回 `-vi2c-force-polling` |
| `nvfb=1` | NullMoth NVIDIA framebuffer | 不装 NVIDIA 驱动时无影响 |
| `nvaccel=1` | NullMoth 加速 | 同上 |
| `nvfbheads=4` | NVIDIA 显示头数量 | 同上 |
| `-nvkmsnosmooth` | NullMoth 关闭 KMS 平滑 | 同上 |
| `nvrmacpibl=1` | 让 NVKMS 自己注册内屏背光（亮度滑块 + 亮度键恢复） | 只有装了 NullMoth 驱动才生效；**若加完卡在 GPU 启动阶段**，删掉它 |
| `-nmhdaoff`（默认不加） | 只关 `NMHDA`（Lilu 插件），**对 26 上的 `NMXAudio.kext` 无效**；加了只会丢 HDMI 音频 | 先[检查双功放](TROUBLESHOOTING.md#speaker-check)，正常时保留 NMXAudio |
| `itlwm_he=1` | 给 BE200 打开 HE / 802.11ax（Wi-Fi 6），6 GHz 的 HE 能力集也走这条；Wi-Fi 6 稳定性依赖它 | 去掉会退回 11ac（2.4/5 GHz）；**Wi-Fi 6/6E 需要它** |
| `-btlfxa2dpcheck` | 启用 BlueToolFixup FixA2DP 的 A2DP 会话恢复补丁（蓝牙耳机放歌没声/断一下没声） | 想去掉补丁行为时删掉；不影响其它蓝牙功能 |
| `amfi_get_out_of_my_way=0x1` | AMFI 放行 | 注入未签名 kext 需要 |
| `amfi=0x80` | AMFI 兼容位 | 同上 |
| `ipc_control_port_options=0` | IPC 端口选项 | 建议保留 |
| `alcid=13` | AppleALC layout 13 | **声卡需要** |
| `alcverbs=1` | 共享 DAC verb hook | **声卡需要，不能去掉** |

---

## 7. 与声卡相关的关键值汇总

| 项 | 值 |
| --- | --- |
| Codec | Realtek ALC287，`10ec:0287` |
| PCI SSID | `17aa:3d6c` |
| Codec SSID（Linux 资料） | `17aa:3906` |
| HDA controller | Intel `8086:7f50` |
| HDEF 路径 | `PciRoot(0x2)/Pci(0x1f,0x3)`（兼容 `0x80`） |
| layout | `13`（`alcid=13`） |
| `layout-id` / `alc-layout-id` | `0D 00 00 00` |
| AppleALC | 1.9.8 共享 DAC 分支，需 `alcverbs=1` |
| 主低音 pin | `0x17`（23） |
| 高音 pin | `0x14`（20） |
| 共享 DAC | `0x02` |
| 功放 | 2 × AW88399，I2C `0x34` / `0x35` |
| AW ACPI | `\_SB.PC02.I2C2.SPKR`，HID `AWDZ8399` |
| AW 固件 | 152416 字节，SHA-256 `1e927c9bca76d868181c0f81df2bccef3cf19c7d0910219f229360c87babd42c`，内置于 kext |
| AW 通道映射 | `0x34 → channel 1`，`0x35 → channel 0` |

---

## 7.1 83WW 专用变体（`EFI-Tahoe-83WW/`）与本文件的差异

本文件第 1–7 节描述的是 **78WW 版**（`EFI-Tahoe-78WW/`）。83WW 变体只改 ACPI 与 USB 映射，其余（kext、Booter、DeviceProperties、Misc、PlatformInfo）与 78WW 版一致：

| 项目 | 78WW 版 | 83WW 版 |
| --- | --- | --- |
| `ACPI > Add` | 原有 DSDT 和 10 张 SSDT | 11 张 SSDT，含 `SSDT-RHUB83.aml`，不注入 APIC 或 DSDT |
| `ACPI > Delete` | DMAR | DMAR 和一张 5466 字节的 CB-01 USB SSDT，保留原厂 APIC |
| `ACPI > Patch` | 9 条 | 12 条，含两条 PC02 补丁和 BAT0、AWAC 修复 |
| `UTBMap` `TXHC` | 3 口 | 5 口（`SS03@4`、`SS04@5`） |
| `boot-args` | 见 §6 | 两份 Tahoe 参数相同，USB 映射及 XhciPortLimit 按 BIOS 区分。 |

含义与验证状态见 [BIOS 版本对照](BIOS-VERSIONS.md)。

---

## 8. 文件校验

发布包根目录提供 `SHA256SUMS.txt`。校验方式：

```sh
shasum -a 256 -c SHA256SUMS.txt
```

> `SHA256SUMS.txt` 本身不包含自己的哈希；下载压缩包后请另外核对发布页给出的 zip SHA-256。
