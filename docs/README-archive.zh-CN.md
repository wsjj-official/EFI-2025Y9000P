> **历史存档** · [返回中文首页](../README.zh-CN.md) · [English](../README.md)
>
> 以下保留旧版首页的调试过程、测试结果、更新记录和致谢。部分配置已过时，安装请以[当前指南](INSTALL.md)和所选 EFI 的 config.plist 为准。四份 EFI 当前均使用 `MacBookPro16,4`。

# Lenovo Legion Y9000P IAX10H（83F5）— OpenCore EFI（macOS 15 + macOS 26）

面向 **Lenovo Legion Y9000P IAX10H / 板号 83F5 / Intel Core Ultra 9 275HX / RTX 5070 Ti Laptop** 的 OpenCore EFI。

**仓库现在是四份 EFI，按「系统版本 + BIOS 版本」选一份用：**

| 目录 | 目标系统 | 适用 BIOS | 状态 |
| --- | --- | --- | --- |
| [`EFI-Sequoia-78WW/EFI/`](../EFI-Sequoia-78WW/EFI) | **macOS 15 Sequoia**（15.2+） | 78WW | 主力、长期验证：外放（ALC287 + 双 AW88399）、BE200 Wi-Fi、蓝牙 A2DP、亮度全部可用 |
| [`EFI-Tahoe-78WW/EFI/`](../EFI-Tahoe-78WW/EFI) | **macOS 26 Tahoe**（26.4+） | **78WW** | 实测能进桌面；装 NVIDIA 驱动前约 1–3 FPS。**2026-12-06 起 Wi-Fi / 蓝牙换成 Eric 驱动：新增隔空投送（仅 iPhone → Mac）与空间音频** |
| [`EFI-Tahoe-83WW/EFI/`](../EFI-Tahoe-83WW/EFI) | **macOS 26 Tahoe**（26.4+） | **83WW** | 2026-11-09 新增：无 `DSDT.aml` + APIC 替换 + 两条 PC02 补丁 + `TXHC` 5 口；2026-11-09 实测进桌面。**2026-12-06 起 Wi-Fi / 蓝牙换成 Eric 驱动：新增隔空投送（仅 iPhone → Mac）与 AirPods 空间音频** |
| [`EFI-Sequoia-83WW/EFI/`](../EFI-Sequoia-83WW/EFI) | **macOS 15 Sequoia**（15.2+） | **83WW** | 2026-11-16 新增：`EFI-Sequoia` 的 kext/boot-args + **83WW 的 ACPI 配方**（`APIC-CPU24` + 两条 PC02 + `TXHC` 5 口）；**未装 NVIDIA 驱动也能进桌面（1–3 FPS）**，用于"先装驱动再升级到 26"的过渡步骤 |

> 四份都套在各自的 `EFI/` 目录里（`EFI-Sequoia-78WW/EFI/`、`EFI-Tahoe-78WW/EFI/`、`EFI-Tahoe-83WW/EFI/`、`EFI-Sequoia-83WW/EFI/`），**直接把这个 `EFI` 目录整个拷到 ESP 根目录即可，不用改名**（覆盖同名 `EFI`，但保留 `EFI\Microsoft`，否则 Windows 引导会丢）。
> **不要混拷**：① 系统维度——Wi-Fi / 蓝牙 kext 分系统版本（15 的两份与 **26 的两份** 现在都用 `AirportItlwm.kext`「隔空投送尝鲜版」）；② **BIOS 维度——`EFI-Tahoe-78WW/` 与 `EFI-Tahoe-83WW/` 不能互换**，前者依赖 78WW 的预打补丁 DSDT，后者的 ACPI 补丁只对 83WW 成立。
>
> **⚠️ BIOS 版本**：**78WW 用 `EFI-Tahoe-78WW/`（或 `EFI-Sequoia-78WW/`）；83WW 用 `EFI-Tahoe-83WW/`（或 `EFI-Sequoia-83WW/`）**。混用会导致开不了机（83WW 配方在 78WW 上会卡在 `\_SB.UBTC._INI` 的 `AE_NOT_FOUND` 连锁，2026-11-09 实测）。详见 [docs/BIOS-VERSIONS.md](BIOS-VERSIONS.md)。

**这一版做成了这几件事：**

1. **Wi-Fi 打通** —— Intel BE200（`8086:272b`），`AirportItlwm` **2.4.0** 直接注入，**不需要 OCLP / 根补丁 / IOSkywalk 回移植**；WPA3-Personal（SAE/H2E）实测可用；
   **隔空投送（尝鲜）**：`-itlawdl` 打开 AWDL，**Mac 端发现 iPhone 已修复**（2026-12-06 版），**实测传输速率约 1 MB/s**、但仍以 iPhone → Mac 方向为主；另外支持 **连接个人热点** 与 **AirPods 空间音频**，详见下面的「隔空投送尝鲜版」说明；
2. **外放修好** —— Realtek ALC287 + 两颗 Awinic AW88399 智能功放（高音 + 低音同时工作，音量/静音正常）；
3. **蓝牙 A2DP 修复** —— AirPods 等设备「能连上、放歌没声 / 断一下就没声」已修（`BlueToolFixup` FixA2DP + `-btlfxa2dpcheck`）；
4. **内屏亮度** —— `nvrmacpibl=1`，由 NullMoth NVKMS 注册背光（需装 NVIDIA 驱动）；
5. **macOS 26 EFI** —— 新增，实测可进系统；**未装 NVIDIA 驱动时仅 1–3 FPS**，详见 [README-macOS26-Tahoe.md](../README-macOS26-Tahoe.md)。

> 发布包已经清空原机 SMBIOS：`SystemSerialNumber` / `MLB` / `SystemUUID` 为空、`ROM` 为 6 字节零。
> **使用前必须用 [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) 生成自己的三码**，否则 iCloud、iMessage、App Store 会不可用（不影响开机与声卡）。

---

## 0. 和旧版（仓库最早那三份 EFI 变体）的区别

仓库最早是三个变体目录：`带NVIDIA驱动修改项EFI`、`不带NVDIA驱动修改项EFI`、`EFI-1401移除OCLP支持带NV驱动修改项`，
后来合并成一份 EFI；2026-10-31 拆成「15 / 26 各一份」，2026-11-09 又按 BIOS 拆成**四份**（78WW / 83WW × 15 / 26）——驱动 ABI 与 ACPI 配方都不同，不能共用。

| 项目 | 旧版（2026-10-14 / 10-16） | 本版 v1.0（2026-10-27） |
| --- | --- | --- |
| Wi-Fi（BE200） | `AirportItlwm 2.3.0`（Ventura 二进制）+ `IOSkywalkFamily` + `IO80211FamilyLegacy`，屏蔽系统 `IOSkywalkFamily`，**系统侧还要装 OCLP-Mod 3.1.9 打根补丁** | `AirportItlwm 2.4.0` 原生注入，**不需要 OCLP、不需要根补丁、不需要 IOSkywalk 那一套** |
| 声卡外放 | `AppleALC` layout 13，能出声但**音量很小**（缺功放驱动） | 增加 `AW88399Driver.kext 0.2`（两颗功放 `0x34`/`0x35` + ACF 固件）+ `AppleALC 1.9.8` 共享 DAC 分支 + `VoodooI2C` dual-resource 补丁，**高音/低音都正常** |
| SIP | `0xFF0F0000` | `0x0A43`（只为放行第三方 kext，保持最小放宽） |
| `Kernel>Block` | 还要屏蔽 `IOSkywalkFamily` | 只剩 `AppleEthernetRL` 一条（让 AppleIGC 接管 I225/I226） |
| 仓库结构 | 三份变体 + `Wi-Fi修复-所需文件/`（含 767 MB 的 OCLP-Mod 安装包） | **四份 EFI**（`EFI-Sequoia-78WW/`、`EFI-Sequoia-83WW/`、`EFI-Tahoe-78WW/`、`EFI-Tahoe-83WW/`）+ 文档 + 检查脚本，OCLP 相关文件全部移除 |
| SMBIOS | 含原机三码 | 清空占位，需自行生成 |

---

## 1. 验证环境

| 项目 | 值 |
| --- | --- |
| 机型 | Lenovo Legion Y9000P IAX10H（同平台 Legion Pro 7i 16IAX10H 可参考） |
| 板号 / DMI | 83F5（ACPI OEM `LENOVO`，OEM Table ID `CB-01`） |
| CPU | Intel Core Ultra 9 275HX（24 核） |
| 内存 | 64 GB |
| 独显 | NVIDIA GeForce RTX 5070 Ti Laptop（PCI `10de:2f58`） |
| 核显 | Intel Arrow Lake iGPU（`8086:7d67`，macOS 下禁用） |
| 无线 | Intel BE200（`8086:272b`） |
| 有线 | Intel I226-V（`8086:125c`） |
| 声卡 | Realtek ALC287（`10ec:0287`，PCI SSID `17aa:3d6c`，codec SSID `17aa:3906`），HDA 控制器在 PCI `80:1f.3` |
| 功放 | 2 × Awinic AW88399（I2C `0x34` / `0x35`，ACPI HID `AWDZ8399`，节点 `\_SB.PC02.I2C2.SPKR`） |
| 屏幕 | 2560 × 1600（内屏由独显输出） |
| 触摸板 | Goodix GXTP5100（I2C，`\_SB.PC02.I2C1`） |
| 系统（验证时） | macOS Sequoia **15.8（24H23，Darwin 24.6.0）**；macOS Tahoe **26.7**（26 的两份 EFI） |
| SMBIOS（hackintosh） | **`MacBookPro16,4`**（MacBook Pro 16" 2019，8 核 45 W 级）；`MacBookPro16,1`（6 核 45 W）实测与之**无性能差别** |
| BIOS | **78WW 与 83WW 都实测可运行**，各用对应 EFI（见第 6 节） |
| OpenCore | **1.0.8**（`OpenCore.efi` 里的版本宏被替换成 `REL-XXX-YYYY-MM-DD`，别拿 `strings` 判断版本） |
| Lilu | 1.7.3 |

---

## 2. 功能状态

| 功能 | 状态 | 说明 |
| --- | --- | --- |
| OpenCore 启动 / macOS 15.8 | ✅ 已验证 | 本 EFI 即实机导出配置 |
| 内置扬声器（高音 + 低音） | ✅ 已验证 | 两颗 AW88399 均 `AW88399Ready = Yes`，播放时 `AmplifierRunning = Yes` |
| 系统音量 / 静音 | ✅ 正常 | AppleALC 共享 DAC 分支镜像 pin17 / pin14 |
| Wi-Fi（BE200） | ✅ 已验证（**WPA3 已可用**） | `AirportItlwm.kext`（尝鲜版 `1b9ae698`，2.4.0，**需 macOS 15.4+**），**无需 OCLP 根补丁**；HE/Wi-Fi 6 **默认开启**（不再需要 `itlwm_he=1`）；**隔空投送已可用（Mac 发现 iPhone 已修复、可连个人热点、速率约 1 MB/s）**；**WPA3-Personal（SAE/H2E）实测可连**，WPA2 也照常可用；6 GHz 的 SSID 解析与关联已修；**Wi-Fi 7（EHT/802.11be）在 macOS 15 上不支持**；26 上 EHT/MLO 仍属实验（本版修了 MLO 加入崩溃） |
| 蓝牙 | ✅ 驱动已加载 + A2DP 修复 | **IntelBluetoothFirmware 2.5.1**（15 的两份）+ IntelBTPatcher 2.5.0 + **BlueToolFixup 20261206 构建**（2.7.3，85,744 B；A2DP / IRK / **空间音频**默认开；26 仍是 FixA2DP 2.7.3）；15 的两份**已禁用 `IntelBTPatcher`**（会与新蓝牙冲突） |
| 触摸板 / 键盘 | ✅ 已验证（GPIO 中断） | 2026-12-19 起**四份 EFI** 用修复版套件：`VoodooI2C` 2.9.1（`319796d7…`，dual-resource 补丁 + 中断套件重编）+ `VoodooI2CHID` `af6d3352…` + 插件 `VoodooGPIO` `05f058ee…` / `VoodooI2CServices` / `VoodooInput` + `ACPI/SSDT-TPDG.aml`，boot-args `-vgpio-mtp-allow-irq`；VoodooPS2Controller 2.3.8 |
| CPU 大小核拓扑 | ✅ 已启用 | `CpuTopologyRebuild 2.0.2`（四份 EFI 都启用，2026-11-21 起）：P 核当主核、E 核当超线程；配合 `ProvideCurrentCpuInfo=true` |
| 电池 / 传感器 | ✅ 驱动已加载 | VirtualSMC 1.3.9 + SMCBatteryManager / SMCProcessor / SMCSuperIO |
| 有线网卡（I226-V） | ✅ 已验证 | AppleIGC 1.9d2，`en0` built-in |
| USB | ✅ 已验证 | USBToolBox 1.2.0 + UTBMap 1.1；`XhciPortLimit = true`（四份 EFI 统一开启） |
| **雷电 4 / USB4**（四份 EFI 已内置） | **83WW ✅ 已实测；78WW ⚠️ 待验证** | 集成 USB4 NHI（`8086:7ec2`，TRP0/1 `7ec4/7ec5`）由 **LNLUSB4 0.7.2** 驱动：40 Gbps 双通道 + PCIe 隧道，见 §3.7。**78WW 的两份也已装入同一驱动，但尚未实机验证**（ACPI 配方与 83WW 不同） |
| NVMe | ✅ 已验证 | NVMeFix 1.1.4，`SetApfsTrimTimeout = -1` |
| 内置麦克风 | ✅ 设备存在 | 本版未单独做录音回放测试 |
| 摄像头 | ⚠️ 未验证 | 取决于 USB 映射 |
| 3.5 mm 耳机口 | ⚠️ 未验证 | 本版未做插孔切换测试 |
| HDMI / DP 音频 | ⚠️ 未验证 | 不属于本版声卡修复范围 |
| 睡眠 / 唤醒 | ⚠️ 未验证 | 未做长时间睡眠测试 |
| 内屏亮度调节 | ✅ 已恢复（需 NVIDIA 驱动） | 固件 DSDT 里只有空的 `_BCM` 桩，常规 SSDT-PNLF 不适用；加 **`nvrmacpibl=1`** 后由 NullMoth 的 NVKMS 自己注册内屏背光，滑块与亮度键都可用。**必须装了 NullMoth 驱动才生效**，没装驱动时滑块仍然是灰的 |
| NVIDIA 独显 | ⚠️ 不在本 EFI | 需单独安装 NullMoth（当前 **3.0**）；**2.7.2 起**都会附带 `NMXAudio.kext`，与声卡冲突，见第 10 节 |
| **macOS 26 Tahoe（`EFI-Tahoe-78WW/` 与 `EFI-Tahoe-83WW/`）** | ✅ 可进桌面（需 NVIDIA 驱动才有正常帧率） | 实测能进系统；**未装 NullMoth 驱动时约 1–3 FPS**，装驱动后正常。**2026-12-06 起两份都换 Eric 驱动：新增隔空投送（仅 iPhone → Mac）与空间音频**；详见 [README-macOS26-Tahoe.md](../README-macOS26-Tahoe.md) |
| iServices | ⚠️ 需自行生成三码 | 发布包已清空 SMBIOS |

---

## 3. 本版修了什么

### 3.1 Wi-Fi（Intel BE200）：原生驱动，彻底去掉 OCLP

**以前为什么必须 OCLP**：Sequoia 里已经没有 `IO80211FamilyLegacy.kext`（只剩新的 `IO80211Family` + `IOSkywalkFamily`），而当时能给 BE200 用的 `AirportItlwm` 是 Ventura 时代的二进制，必须挂在老的 `IO80211FamilyLegacy` 上。旧方案因此需要：

- `Kernel>Add` 加 `IOSkywalkFamily` / `IO80211FamilyLegacy` / `AirportItlwm`（Ventura 版）；
- `Kernel>Block` 屏蔽系统自带 `IOSkywalkFamily`；
- `csr-active-config = 0xFF0F0000`；
- **系统侧再装 OCLP-Mod 3.1.9 打 `Post-Install Root Patch`**（替换 `wifip2pd`、合并 `IO80211.framework`）。

**现在的做法**：`AirportItlwm.kext`（尝鲜版 `ac9f096`）**2.4.0**（`com.zxystd.AirportItlwm`，`IOPCIMatch` 含 `0x272B8086`）直接注入，其余一概不需要：

| 项目 | 旧版 | 本版 |
| --- | --- | --- |
| `IOSkywalkFamily` / `IO80211FamilyLegacy` | 需要 | **不需要** |
| `Kernel>Block: IOSkywalkFamily` | 需要 | **没有** |
| OCLP-Mod / 根补丁 | 需要 | **不需要** |
| `csr-active-config` | `0xFF0F0000` | `0x0A43` |

验证：

```sh
kextstat | grep -i airportitlwm            # com.zxystd.AirportItlwm 2.4.0
system_profiler SPAirPortDataType | head -30
wdutil info                                 # SSID / BSSID / RSSI / 信道
```

**本版驱动（2026-12-06 更新）**：**两份 15（Sequoia）的 Wi-Fi 驱动是「隔空投送尝鲜版」`1b9ae698`**（`AirportItlwm.kext`，`com.zxystd.AirportItlwm` 2.4.0 Debug，`MinKernel 24.4.0` → **要求 macOS 15.4+**）；26 的两份仍是 `AirportItlwm-Tahoe-BE200`。`_FIX31_20261109` 那一版的 MLO / 5 GHz / 6 GHz 修复都还在，额外加的是 AWDL（隔空投送）这条链路。

> ⚠️ **隔空投送尝鲜版的能力边界（实测）**
>
> - **发现已双向**：2026-12-06 版修掉了「Mac 看不到 iPhone」——iPhone 端能发现 Mac，Mac 端也能看到 iPhone。
> - **传输仍以 iPhone → Mac 为主**：Mac → iPhone 方向尚未验证稳定，卡在 `SYN_SENT` 的老问题不保证已解决。
> - **速度约 1 MB/s**：改用统一的 Skywalk 数据面后实测比早期（约 60 KB/s）快一个数量级；1 GB 级文件仍要十几分钟。
> - **必须用 2.4 GHz 测**：5 GHz 主站下 ROC 窗口与 iPhone 的 AW 对不上，容易搜不到设备。
> - **个人热点**：可以连接 iPhone 的个人热点上网（旧版的热点问题已修）。
> - **空间音频**：新版 `BlueToolFixup` 默认开启空间音频 / 头部追踪（AirPods Pro / Max）。
> - **开关**：boot-args 里 **`-itlawdl`** 打开 AWDL；`-itlawdlcoex` 是"联网时让隔空全速、暂让主网 STA 发送"的可选开关（默认关）；`-itlawdlllw` / `-itlawdlstanding` 在这一版驱动里**已经不存在**，写了也不生效。
> - 想要稳定省心的普通 Wi-Fi：把 `-itlawdl` 去掉即可，其余行为不变。

**HE / Wi-Fi 6**：驱动**默认开启 HE**，四份 EFI 都已去掉 `itlwm_he=1`；驱动仍认 `itlwm_he` / `itlwm_cc` / `itlwm_tsleep`，需要时再加。

**驱动来源**：[**Ersiter/AirportItlwm-BE200**](https://github.com/Ersiter/AirportItlwm-BE200) —— BE200 的专用分支，目前仍在**内测阶段**，还没有合并进 `OpenIntelWireless/itlwm` 主仓库，也没有对应的正式 release，所以上游仓库看起来"没更新"是正常的。

> **连接建议（2026-10-30 更新）：WPA3-Personal（SAE）已实测可用**，可以直接用 H2E 的 WPA3 热点。
>
> - WPA3 默认走 **H2E-only**，所以 **AP 必须支持 H2E**；只支持传统 HnP 的老 WPA3 路由器连不上（HnP 是默认不编译的实验路径）；
> - 连不上 WPA3 时先看路由器有没有「WPA3 / H2E」选项，或先把加密切回 **WPA2-Personal（AES）** 验证网卡本身正常；
> - **WPA2-Personal（AES）与 WPA2-Enterprise（PEAP）仍然完全可用**，想稳一点可以用 WPA2；
> - 不建议伪造监管域来强行开 6 GHz 信道。

**隔空投送（2026-12-06 起，尝鲜）**：15 的两份（`1b9ae698`）与 26 的两份（**`44ff4705`**，20261216 构建）都用带 AWDL 的驱动，boot-args 打开 `-itlawdl`；**Mac 发现 iPhone、个人热点、空间音频都已可用**，实测速率约 **1 MB/s**，传输仍以 **iPhone → Mac** 为主，建议 2.4 GHz。

其余限制：**6 GHz 关联仍待现场验证**；**Wi-Fi 7/EHT/MLO 未测试**；扫描偶尔不稳，扫不到列表时用「加入其他网络…」手填 SSID + 密码。

### 3.2 声卡（ALC287 + 双 AW88399）

把 Linux 下同机型的 AW88399 修复流程搬到 macOS：

| 组件 | 版本 | 作用 |
| --- | --- | --- |
| `AW88399Driver.kext` | 0.2 | 通过 VoodooI2C 访问 `0x34` / `0x35` 两颗 AW88399，加载 `aw88399_acf.bin` 固件，按播放状态启停功放 |
| `VoodooI2C.kext` | 2.9.1 修复版（**`319796d7…`**，149,176 B：最新源码 + dual-resource 补丁重编） | SPKR 的两个 I2C 资源分别发布 nub（0x34 / 0x35）；四份 EFI 都是这一版（2026-12-19 起，见 §3.8） |
| `AppleALC.kext` | 1.9.8（共享 DAC 分支） | pin17（低音）与 pin14（高音）共用 DAC02，镜像音量/静音，避免 4 声道错配 |
| `config.plist` | — | `layout-id = 13`、`alc-layout-id = 13`、`alcid=13`、`alcverbs=1` |

**修掉的一个关键配置错误**：旧配置把 HDEF 的 `layout-id` 写成了 ASCII 字符串 `"0d000000"`（8 字节），而不是 4 字节小端 `0D 00 00 00`。这会让 AppleALC 的 layout 13 守卫失效、共享 DAC 补丁不生效。本版已改正，并同时保留 `PciRoot(0x2)` 与 `PciRoot(0x80)` 两条路径（本机 HDA 在 bus `0x80`，两条都注入避免解析差异）。

进系统后一键检查：

```sh
bash tools/check-audio.sh
```

期望看到：两个 `SPKR` nub（`i2cAddress = 52 (0x34)` / `53 (0x35)`）、`AW88399Ready = Yes`、`AW88399LastError = 0`、播放时 `AW88399AmplifierRunning = Yes`、`ALC287SharedDACPrimaryPin = 23`、`SecondaryPin = 20`、`LastError = 0`。
原理与排错见 [docs/AUDIO-AW88399.md](AUDIO-AW88399.md)。

#### ⚠️ 升级 NVIDIA 驱动到 2.7.2 及以后（含 2.9 / 3.0）会顶掉声卡（实测）

NullMoth **2.7.2 / 2.9 / 3.0** 的安装包都会**替换掉 `SimpleHDA` 那条 HDA 路径**，往 `/Library/Extensions` 里装一个 `NMXAudio.kext`，结果：

- **音量开到最大会爆音**（破音）；
- **`AW88399Driver` 不生效 → 外放声音明显变小**（功放拿不到正确的 HDA 信号）。

也就是说：2.7.2 装上之后，显卡正常了，但外放退回到"没功放"的状态。修复方法是把那个 kext 删掉、重建内核缓存，重启后回到 `SimpleHDA` / `NMHDA` 的路径：

```sh
sudo rm -rf /Library/Extensions/NMXAudio.kext && sudo kmutil install --update-all
```

> 删完建议重启一次，再跑 `bash tools/check-audio.sh` 确认 `AW88399Ready = Yes`、播放时 `AW88399AmplifierRunning = Yes`。
> 这个操作只影响音频 kext，不会动 NVIDIA 的 `NVRM` / `NVAccel` / `NVRMFB` / `NVRMAGDC`，显卡功能不受影响。

### 3.3 彻底移除 OCLP 依赖

- 本包**不含**任何 OCLP / OCLP-Mod 组件，也不需要 `Post-Install Root Patch`；
- `Kernel>Block` 里不再有 `IOSkywalkFamily`，`Kernel>Add` 里不再有 `IOSkywalkFamily` / `IO80211FamilyLegacy`；
- Wi-Fi 与蓝牙全部由 kext 完成，`csr-active-config = 0x0A43` 即可（旧方案要求 `0xFF0F0000`）；
- 旧仓库里的 `Wi-Fi修复-所需文件/`（含 767 MB 的 OCLP-Mod 安装包、`Ventura.zip` 等）已整体删除。

> OCLP 仍然只在一种场景下有用：给**非原生支持的显卡**做系统级补丁（例如本机的 NVIDIA 走的是 NullMoth 那一套，也不是 OCLP）。本 EFI 的 Wi-Fi / 声卡 / 蓝牙均与 OCLP 无关。

### 3.4 蓝牙：A2DP 无声修复（2026-10-29）

**症状**：Intel 蓝牙 + AirPods Pro 2（固件 8B39 及相近版本）能连上、能切降噪、音量也正常，但**放音频没有声音**，或者**音频会话一断就彻底没声**。

**原因**：macOS 蓝牙栈在第三方（Intel）控制器上的 **A2DP 会话恢复缺陷**，不是耳机或手机的问题。

**做法**：换入带 A2DP 修复的 `BlueToolFixup.kext`（15 的两份现在是 **Eric 20261206 构建**（2.7.3，85,744 B）、26 是 **2.7.3 FixA2DP**，后者来自 [hexxyan/BlueToolFixup-FixA2DP](https://github.com/hexxyan/BlueToolFixup-FixA2DP)），并在 boot-args 增加 **`-btlfxa2dpcheck`**（补丁靠这个参数才启用；没有它补丁不生效，也不影响原有蓝牙功能）。

| 项目 | 值 |
| --- | --- |
| Bundle ID | `as.acidanthera.BlueToolFixup`（不变） |
| 版本 | 15 的两份 `Eric 20261206`（2.7.3，85,744 B）；26 的两份 **Eric 2.8.1 Debug**（构建 `84ee03a`，86,160 B，`ebbbb396…`） |
| `Kernel>Add` | 仍是原来那一条（`MinKernel 19.0.0`，`Arch Any`），只换了 kext 本体 |
| 依赖 | `IntelBluetoothFirmware` 保留启用；**`IntelBTPatcher` 必须禁用**（会与新版 BlueToolFixup 的 bluetoothd 补丁冲突） |

验证：

```sh
sysctl -n kern.bootargs | grep -- -btlfxa2dpcheck      # 必须能看到
kextstat | grep -i bluetoolfixup                        # 应加载
```

**四份 EFI 的蓝牙版本分两种**：15 的两份用 **Eric 20261206（2.7.3，85,744 B）**、26 的两份用 **Eric 2.8.1（86,160 B）**，两者都默认开本地钥匙串 / IRK 列表 / **空间音频**，也都认 `-btlfxa2dpcheck`，都能修 AirPods「连上没声」。
两份的 `IntelBluetoothFirmware` / `IntelBTPatcher` 保持各自版本（15 是 2.5.0 / 2.5.0，26 是 2.5.1 / `-BE200-25x`），**不要跟着换**。

> 注意：26 原来那份 BE200 实验版带的是 `-btlfxbe200key`，FixA2DP 版不认这个参数，所以 26 的 boot-args 里已经把它换成了 `-btlfxa2dpcheck`。两个补丁是两条分支，**不能同时启用两个 `BlueToolFixup`**。

然后连 AirPods 听歌，特意做几次「暂停 / 继续 / 切走再切回」，确认每次都有声。

> 注意：**不要**为了切设备反复长按 AirPods 盒背重置（会清掉所有配对）。回退：换回原版 `BlueToolFixup` 2.7.3（acidanthera/BrcmPatchRAM）并从 boot-args 删掉 `-btlfxa2dpcheck`。

---

### 3.5 CPU 性能与电源管理（2026-12-08 实测调整）

三个改动，都是为了"不热、不降频"，与系统版本无关（15 / 26 通用）：

| 项目 | 调整 | 原因 |
| --- | --- | --- |
| `Kernel > Quirks > AppleXcpmForceBoost` | **true → false** | 原来强制所有核跑最高睿频，55 W 的机器会持续发热、撞温度墙后反而降频；关掉后按需升频 |
| `PlatformInfo > Generic > SystemProductName` | `MacBookPro16,2` → **`MacBookPro16,4`** | 16,2 是 13" 2020（**4 核 28 W 级**），16,4 是 16" 2019（**8 核 45 W**），电源表更接近 24 核 / 55 W |
| `ACPI > SSDT-PLUG-ALT.aml` | 48 个 `C0xx` 对象 → **24 个** | 只给真实存在的处理器注入 `plugin-type=1`，不声明不存在的核 |

- 实测：`MacBookPro16,1`（6 核 45 W）与 `16,4` **没有性能差别**，最终统一用 `16,4`；
- **换机型后三码要重生成**（`GenSMBIOS` 选对应机型），否则 iCloud / iMessage / App Store 不可用；
- 还想再进一步：加 `CPUFriend` + `CPUFriendDataProvider`（用 `CPUFriendFriend` 按 55 W / 实际频率生成），可覆盖成更贴合的电源表；本仓库暂未内置。

---

### 3.6 解锁 Legion 的 30 W 功耗墙（`LegionCpuPower`，2026-12-09）

来源：[**watchthelight-labs/WTLLegionCpuPower**](https://github.com/watchthelight-labs/WTLLegionCpuPower)（v0.4.2，ISC）。
它针对 **Legion + Core Ultra 200HX** 在 macOS 上的两个真实瓶颈做了修复，本仓库四份 EFI 都已内置该 kext：

| 瓶颈 | 现象 | 插件怎么修 |
| --- | --- | --- |
| **隐藏的 30 W 功耗墙** | 固件把 MSR `0x610` 设成 120 W / 168 W，但 **MCHBAR+0x59A0 的副本留在 30 W / 30 W**；Windows 下 Lenovo Vantage 会抬，macOS 下没人抬 → 24 核共享 30 W | 把 `0x610` 的限制写进 MCHBAR（固件锁了则跳过并报 `locked`） |
| **HWP 单位错配** | XCPM 用 `max=54`（100 MHz 步进）写 `IA32_HWP_REQUEST`，而 Arrow Lake 的 HWP 字段是每核性能单位（P 核 ≈61 MHz / E 核 ≈70 MHz）→ P 核卡 3.3 GHz、E 核 3.8 GHz | 接管 HWP，按真实单位给每核写最低/最高范围 |

作者在同 CPU（275HX）实测：1 线程 **+33~37 %**、8 线程 **+39 %**、24 线程 **+57 %**（24 线程 30 W → 83 W）。

**安装（本仓库已内置）**

| EFI | `MinKernel` | `MaxKernel` |
| --- | --- | --- |
| `EFI-Sequoia-*`（15） | `24.0.0` | `25.99.99` |
| `EFI-Tahoe-*`（26） | `25.0.0` | `25.99.99` |

`Kernel > Add` 里紧跟 `Lilu.kext`，`ExecutablePath = Contents/MacOS/LegionCpuPower`。

**验证**

```bash
sysctl machdep.xcpm.mode        # 1 = XCPM 已接管
sysctl debug.legioncpu.status
# 期望: ... pl 1 (guard 1 ...), mchbar mapped, hwp 1 (rewrites 24 ...)
```

**开关 / 排错**

| 用法 | 作用 |
| --- | --- |
| `-legioncpunohwp` | 只保留功耗墙修复，不接管 HWP（**避开了唯一的 panic 风险点**） |
| `-legioncpunopl` | 只保留 HWP 修复 |
| `-legioncpunofan` | 风扇模式强制 auto |
| `-legioncpuoff` | 整个插件关闭 |
| `sudo sysctl -w debug.legioncpu.epp=0/32/128` | 性能 / 平衡 / 省电（默认 32） |
| `sudo sysctl -w debug.legioncpu.guard=0` | 跑分时关热量保护 |

**注意**

- **HWP 修复需要 Darwin 25 的内核符号 `_xcpm_hwp_enabled`**：26 上完整生效；**15 上只有功耗墙那半边生效**（`hwp` 自动为 0，不报错）；
- 插件用 `mp_rendezvous_no_intrs` 跨核写 MSR，**核心不响应会 panic**（0.4.2 已把频率从 1 秒降到 60 秒一次）；遇到 `mp_rendezvous` / `mp_kdp_enter` 栈就加 `-legioncpunohwp`；
- 风扇部分依赖 DSDT 里的 `\_SB.GZFD`（本机 78WW 的 DSDT 里有 `GZFD` / `WMAE` / `WMAB` / `WMAA`），`sysctl debug.legioncpu.fan=1` 可开全速；
- 解锁后**热会成为新瓶颈**（满载封装 100–104 °C，靠 CPU 自身热保护）。

---

### 3.7 雷电 4 / USB4（`LNLUSB4`，2026-12-14 实测可用）

来源：[**yuanshuai2017/LNLUSB4**](https://github.com/yuanshuai2017/LNLUSB4)（0.7.2）。它原本面向 Lunar Lake-M，本仓库用的是它的 **Arrow Lake-HX** 移植分支：驱动按 PCI 匹配到集成 USB4 NHI（`8086:7ec2`，class `0c0340`）后自己实现 USB4 SW CM——40 Gbps 双通道绑定、PCIe 隧道、热插拔、S0ix，并自建 `IOThunderboltController` 节点让「系统信息 → 雷雳/USB4」能显示。

| 项 | 说明 |
| --- | --- |
| 移植改动 | `Info.plist` 的 `IOPCIMatch` 加 `0x7ec28086`；`discoverTRPBridges()` 把 TRP0/1 映射到 `0x7ec4/0x7ec5`（`ARL_PCI_DEVICE_*`） |
| 内置位置 | **四份 EFI 都已内置**（`EFI-Sequoia-78WW/`、`EFI-Tahoe-78WW/`、`EFI-Sequoia-83WW/`、`EFI-Tahoe-83WW/` 的 `EFI/OC/Kexts/LNLUSB4.kext`，同一个二进制 `e1c7f1bc…`，137,384 B） |
| `Kernel > Add` | 15 份：`MinKernel 24.0.0 / MaxKernel 24.99.99`；26 份：`25.0.0 / 25.99.99`；`Arch = x86_64` |
| 实测 | **83WW + macOS 15 / 26**：雷电口按 USB4/雷电 4 工作，`system_profiler SPThunderboltDataType` 有设备 |
| 回退 | boot-args 加 **`-lnlusb4_off`** 完全跳过加载；或把 `Kernel > Add` 该条 `Enabled` 改 false |
| **78WW 状态** | ⚠️ **已装入，未实测**。78WW 与 83WW 的 EFI 实现不同：78WW 注入预打补丁的 `DSDT.aml`；83WW 不加载 DSDT、改用 `APIC-CPU24` + 两条 `PC02` 补丁。78WW 的 `DSDT.aml` 里 `TDM0` / `TRP0` / `TRP1` / `UBTC` / `USB4` 都在，且 `LNLUSB4` 按 PCI ID 匹配驱动、不依赖 83WW 的两条 PC02 补丁，理论上可用，**但没有实机验证过** |
| 未覆盖 | USB4 内部 DP 隧道、XDomain、多级菊花链上游尚未实现（Type-C DP Alt Mode 独立可用） |

**78WW 怎么验证（未实测，验证后更新本节）**：

```bash
# 1) 看有没有雷雳/USB4 设备（期望有，而不是 No hardware was found）
system_profiler SPThunderboltDataType
# 2) 看 ACPI 设备是否在（期望 TDM0 / TRP0 / TRP1 都在）
ioreg -l -p IODeviceTree -w0 | grep -iE "TDM0|TRP0|TRP1"
# 3) 插 USB4 / TB3 硬盘盒，确认出现 PCIe 隧道（IONVMeController，Link Width x4 / 8.0 GT/s）
ioreg -l | grep -iE "IONVMeController|Link Width|Link Speed"
```

| 78WW 结果 | 处理 |
| --- | --- |
| 三条命令都正常 | 把本节与 §2 的「待验证」改成「✅ 已实测」，并更新 CHANGELOG |
| `SPThunderboltDataType` 没有设备，但 `TDM0` 在 | 检查 `TDM0._PS0` / `\_SB._OSC` 在 78WW 固件下是否返回正常；必要时对照 83WW 的两条 PC02 补丁方向排查 |
| `TDM0` 不在 | 78WW 的 `If (PCHA)` 块可能还挡着 TB 子树，需要在 78WW 的 DSDT 配方上补类似 PC02 的拆法 |
| 出问题需要立刻回退 | boot-args 加 `-lnlusb4_off`，或把 `Kernel > Add` 中 `LNLUSB4.kext` 的 `Enabled` 改 `false` |

---

### 3.8 触控板 GPIO 中断 + 双功放（`VoodooI2C` 重编修复版，2026-12-19 实测通过，四份 EFI 采用）

Ersiter 的 **TouchpadInterrupt-20261214** 套件把触控板从轮询改成 GPIO 中断。它自带的新 `VoodooI2C`（`c14e5f10…`，151,064 B）缺少旧版的 **dual-resource 补丁**，试装时两个问题先后出现；最终用在最新源码（`feat/meteor-point-s` `0ba1a67`）上打 `patches/0001-dual-resources-and-arrow-lake.patch` 重编出的修复版核心解决，**2026-12-19 实机实测通过**。

| 项 | 内容 |
| --- | --- |
| ACPI | **`SSDT-TPDG.aml`**（184 B，`3a943576…`）→ `EFI/OC/ACPI/`；`ACPI > Add` 启用一条 `SSDT-TPDG: touchpad GPIO interrupt (2026-12-14 set)` |
| kext（整套来自 `VoodooI2C-fixed-20261219`，**不要与旧版混用**） | `VoodooI2C.kext`：修复版核心 **`319796d7…`（149,176 B，2.9.1，带 dual-resource 补丁）** + 新 `Info.plist` + 插件 `VoodooGPIO` `05f058ee…`（385,040 B，含 `VoodooGPIOMeteorPointS`）、`VoodooI2CServices` `18f87186…`（60,288 B）、`VoodooInput` `1df71152…`（88,224 B）；`VoodooI2CHID.kext` `af6d3352…`（219,408 B，带 `InputSource` / `InterruptResetStatus`） |
| boot-args | 四份 EFI 一致：**去掉 `-vi2c-force-polling`，加 `-vgpio-mtp-allow-irq`** |
| 实测结果 | 触控板 `InputSource = Interrupt`、`InterruptResetStatus = 0`；`SPKR` 下 `i2cResourceCount = 2`，**两个 `AW88399Driver` 实例**（`i2cAddress` 52 = 0x34、53 = 0x35）；`afplay` 左右声道测试音正常（2ch / 48 kHz）；不再卡死 |
| 范围 | 仓库四份 EFI（`EFI-Sequoia-78WW` / `EFI-Sequoia-83WW` / `EFI-Tahoe-78WW` / `EFI-Tahoe-83WW`）+ 两份测试 EFI（`EFI-83WW-test\EFI-Sequoia-83WW` / `EFI-Tahoe-83WW`）全部同步；实测环境 BIOS 83WW + macOS 26.7.3（25G342）；15 的两份同套件已同步但未单独实测 |

**验证命令**：

```sh
ioreg -r -n VoodooI2CHIDDevice -d1 -l -w0 | grep -E 'InputSource|ResetStatus'   # Interrupt / 0
ioreg -l -w0 -r -c VoodooI2CDeviceNub | grep -E 'IOName|i2cAddress|i2cResourceCount'  # SPKR 52 与 53，i2cResourceCount = 2
ioreg -l -w0 | grep -c '+-o AW88399Driver'                                        # 2
```

**当天走过的弯路（存档）**：① 新套件原版整装 → 缺 dual-resource 补丁 → 外放**单声道**；② 把旧补丁核心 `231c3ff0…` 混进新版插件 → 符号表虽兼容，但实机**一用触控板就卡死**（不可混用）；③ 整套回退到旧版轮询（commit `5f145b3`，稳定）；④ 重编修复版核心 `319796d7…` → **通过**（当前）。

**备注**：修复版核心是用 CLT 的 clang 手工复现 xcodebuild 编出的（13 个源文件 + 自生成 `kmod_info.o`，未签名；靠 OpenCore 注入 + AMFIPass / `amfi=0x80` 加载）。编译输入与校验见 `E:\macos\VoodooI2C-fixed-20261219\`（`README.md`、`COMPILE-INFO.md`、`checksums.txt`）。

---

## 4. 目录结构

```text
├── EFI-Sequoia-78WW/
│   └── EFI/                      ← macOS 15 用：直接把这个 EFI 目录整个拷到 ESP 根目录（不用改名）
│       ├── BOOT/BOOTx64.efi
│       └── OC/
│           ├── ACPI/             ← DSDT + 9 个 SSDT（与 26 共用同一套）
│           ├── Drivers/          ← HfsPlus / OpenRuntime / ResetNvramEntry / OpenCanopy
│           ├── Kexts/            ← 28 个 kext bundle（含 AirportItlwm「尝鲜版」、AW88399Driver）
│           ├── Resources/        ← OpenCanopy 图标/字体/语音
│           ├── Tools/            ← NullMothSafe.efi
│           ├── Logs/             ← OpenCore 日志落盘目录（默认关闭，排错时再开）
│           ├── config.plist      ← 当前配置（三码已清空，需自行填写）
│           └── OpenCore.efi
├── EFI-Sequoia-83WW/
│   └── EFI/                      ← macOS 15 + **BIOS 83WW** 用：APIC-CPU24 + 两条 PC02 + TXHC 5 口 + TSC_sync_margin=0
│       ├── BOOT/BOOTx64.efi
│       ├── finish-setup.sh       ← 拷到 ESP 后可直接在 Recovery 里跑
│       └── OC/                   ← Wi-Fi 同 15（尝鲜版），其余同 EFI-Sequoia-78WW
├── EFI-Tahoe-78WW/
│   └── EFI/                      ← macOS 26 用：同样整个 EFI 拷到 ESP 根目录
│       ├── BOOT/BOOTx64.efi
│       └── OC/                   ← Tahoe 专用 kext（NMHDA / SimpleHDA / AW88399 25.x / AirportItlwm-Tahoe-BE200 / IntelBT 25x）
├── EFI-Tahoe-83WW/
│   └── EFI/                      ← macOS 26 + **BIOS 83WW** 用：无 DSDT、带 APIC-CPU24 与两条 PC02 补丁
│       ├── BOOT/BOOTx64.efi
│       └── OC/                   ← 其余与 EFI-Tahoe 相同（kext / UTBMap 5 口 / 蓝牙 A2DP）
├── README-macOS26-Tahoe.md       ← macOS 26 EFI 的详细说明（改动清单、取舍、排错）
├── docs/
│   ├── AUDIO-AW88399.md          ← 声卡拓扑、Linux 对照、验证与排错
│   ├── CHANGELOG.md              ← 变更记录
│   ├── EFI-DETAILS.md            ← ACPI / Kext / config 各段 / Quirks
│   ├── INSTALL.md                ← BIOS、三码、复制 EFI、首次启动
│   └── TROUBLESHOOTING.md        ← 启动 / 声卡 / Wi-Fi / 触摸板 / NVIDIA
├── tools/
│   └── check-audio.sh            ← 一键检查声卡链路
├── finish-setup.sh               ← 26 没驱动时跳过设置界面（Recovery 里跑）
├── README.md                     ← 本文件
├── SHA256SUMS.txt                ← 全包校验和
└── THIRD-PARTY.md                ← 第三方组件与许可
```

---

## 5. 快速安装

> 详细步骤见 [docs/INSTALL.md](INSTALL.md)。

1. **备份**你现在能启动的 EFI 到另一块盘或 U 盘。
2. 按系统选一份，把对应的 **`EFI` 目录整个**复制到 FAT32 的 EFI 分区根目录（不用改名；**保留** `EFI/Microsoft`，否则 Windows 引导会丢）：
   - macOS 15 + **BIOS 78WW** → `EFI-Sequoia-78WW/EFI`
   - macOS 15 + **BIOS 83WW** → `EFI-Sequoia-83WW/EFI`（未装 NVIDIA 驱动也能进桌面，是升级到 26 的过渡站）
   - macOS 26 + **BIOS 78WW** → `EFI-Tahoe-78WW/EFI`（先用 [README-macOS26-Tahoe.md](../README-macOS26-Tahoe.md) 过一遍它的取舍与装驱动顺序）
   - macOS 26 + **BIOS 83WW** → `EFI-Tahoe-83WW/EFI`（差异见 [docs/BIOS-VERSIONS.md](BIOS-VERSIONS.md)）
3. 用 GenSMBIOS 生成 **`MacBookPro16,2`** 的三码：`SystemSerialNumber`、`MLB`、`SystemUUID`；
   `ROM` 填有线/无线网卡的 MAC（去掉分隔符，6 字节）。
4. 用 ProperTree / Xcode 填进 `config.plist` 的 `PlatformInfo > Generic`。
5. BIOS 按第 6 节设置。
6. 进 OpenCore 先执行一次 **`Reset NVRAM`**，再选 macOS。
7. 进系统后跑 `bash tools/check-audio.sh` 确认声卡链路。

### 5.1 macOS 26 首次安装：没装 NVIDIA 驱动时，用 `finish-setup.sh` 跳过设置界面

**症状**：26 上还没装 NVIDIA 驱动时，第一屏设置界面（语言选择 / Setup Assistant）画不出来——屏幕全黑、只有一个能动
的光标；而驱动只能在系统跑起来之后才装得上，形成死循环。

**做法**（2026-11-17 实测，BIOS 83WW + 26.x）：

1. 装机完成后，开机进 **Recovery**（OpenCore 菜单里可见）→ 实用工具 → 终端；
2. 确认 1401 的 U 盘挂着，执行：

   ```sh
   sh "/Volumes/1401/NullMoth/finish-setup.sh"
   ```

   也可以直接用本仓库的这份：`sh "/Volumes/<U盘>/finish-setup.sh"`。

3. 脚本会交互式问账号名 / 全名 / 密码，然后：
   - 在目标卷的 `dslocal` 里建一个 **管理员** 账号（UID 501），建家目录；
   - 默认写入 `kcpassword` + `autoLoginUser`（**自动登录**，跳过同样画不出来的登录窗口）；
   - `touch .AppleSetupDone` 把"设置已完成"标记上。
4. `reboot`，正常启动 → 会进剩余的配置界面 → 然后进桌面。**此时仍然很卡（约 1–3 FPS），这是正常的**：
   仍然只有固件帧缓冲在推像素。
5. 在桌面直接用 **1401 Mac app** 装 NullMoth，重启后恢复正常帧率。

**回退 / 注意**

- 不想要自动登录：加 `--no-autologin`（登录窗口若也是黑的，就点屏幕中间 → 输密码 → 回车）；
- 装好驱动后到「系统设置 → 用户与群组 → 自动登录」关掉，并删掉 `/private/etc/kcpassword`；
- 自动登录会把密码以可逆形式写到盘上（`kcpassword`），共享机器不要开；
- 脚本对"已经有账号 / 已经 `.AppleSetupDone`"的系统会直接退出，不会动任何东西；
- 这份脚本来自 1401 工具链，仓库里的副本与 1401 盘中那份相同，方便直接取用。

---

## 6. BIOS 设置

| 项目 | 值 | 原因 |
| --- | --- | --- |
| **Secure Boot** | **关闭** | 配置里 `SecureBootModel = Disabled`、`Vault = Optional`，开着会拦引导链 |
| **VT-d** | **关闭** | `ACPI>Delete` 丢弃 `DMAR`（Core Ultra 在它存在时内核交接处会卡），且 `DisableIoMapper = true` |
| CPU 虚拟化（VT-x） | 可开启 | 与上面两项无关 |
| 启动模式 | UEFI（不要 Legacy/CSM） | OpenCore 只走 UEFI |
| 硬盘模式 | AHCI / 纯 NVMe（不要 Intel RST/RAID） | macOS 不认 RST |
| Above 4G Decoding / Resizable BAR | **保持默认** | 配置里 `ResizeAppleGpuBars = -1`、`ResizeGpuBars = -1`（交还固件原值）；固定 8 GB 重设会让固件在进选择界面前挂住 |
| 显卡模式（MUX / Hybrid / Discrete） | 按需 | 内屏交给独显 = 有画面但开机多 ~98 秒（第 8 节）；混合/集显模式内屏无输出 |

### BIOS 版本：78WW 与 83WW 各用一份 EFI

| BIOS | 用哪个 EFI | 触控板 | 雷电口 USB 3.2 | 说明 |
| --- | --- | --- | --- | --- |
| **78WW** | `EFI-Tahoe-78WW/EFI` | ✅ | ✅ | 靠 `DSDT.aml`（78WW 预打补丁，拆掉 `If (PCHA)`） |
| **83WW** | `EFI-Tahoe-83WW/EFI` | ✅ 已实测 | ✅ 已实测 | 不加载 DSDT；改用 `APIC-CPU24.aml` + 两条 PC02 补丁 + `TXHC` 5 口 |

**两者不能混用**：
- `EFI-Tahoe-78WW/`（78WW）放到 83WW 上 → 触控板消失、雷电口只剩 USB 2.0；
- `EFI-Tahoe-83WW/` 放到 78WW 上 → **开不了机**：78WW 的 `If (PCHA)` 块里还包着 `UBTC` / `UCM` / `UCH` / `UBST` / `DGPB` / `DGPS` 这些设备，拆开后它们的 `_INI` 找不到 `UBSC`（Region）等依赖，刷一串 `AE_NOT_FOUND`（2026-11-09 实测）。

> `EFI-Tahoe-83WW/` 是基于一份**已在 83WW 上实测可用**的同机型 EFI 整理的：去掉了它的核显驱动部分（`XeGfxIntelFB`、`SSDT-DGPU-HYB`、`-nmintelfboff` 等），保留本仓库的蓝牙 A2DP 修复。**2026-11-09 已在 83WW 上实机验证通过**（进桌面、触控板、雷电口 USB 3.2 正常）。详见 [docs/BIOS-VERSIONS.md](BIOS-VERSIONS.md)。

其余 BIOS 设置见上表。

---

## 7. 启动参数

> **2026-11-09 起默认「静默启动」：四份 EFI 的 `boot-args` 都去掉了 `-v`。** 实测去掉后开机明显变快（verbose 阶段要逐行往屏幕上画字，非常吃时间）。日常使用不需要 `-v`；**排错时再临时加回**（加一个 `-v` 即可，`keepsyms=1` 建议保留）。

**macOS 15（`EFI-Sequoia-78WW/` 与 `EFI-Sequoia-83WW/`）**

```text
keepsyms=1 nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsnosmooth
amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0
alcid=13 alcverbs=1 nvrmacpibl=1 -btlfxa2dpcheck -itlawdl -vgpio-mtp-allow-irq
```

（15 的两份不带 `TSC_sync_margin=0`；`-itlawdl` 不需要时删掉即可）

**macOS 26（`EFI-Tahoe-78WW/` 与 `EFI-Tahoe-83WW/`，2026-12-06 起两份一致；2026-12-22 起两份都带 3 个 NullMoth 1401 参数）**

```text
keepsyms=1 -ibtcompatbeta gfxrst=4 nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsnosmooth
amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0
alcid=13 alcverbs=1 nvrmacpibl=1 -btlfxa2dpcheck -itlawdl TSC_sync_margin=0 -vgpio-mtp-allow-irq
nvrmtgp=1 nvrmgps=1 nvrmnvpcf=1   # 2026-12-22 NullMoth 1401 起：26 两份（78WW + 83WW）都有
```

（26 的两份都是新驱动：**不再需要 `itlwm_he=1`**（默认开 HE）、**带 `-itlawdl`**（隔空投送）、**带 `TSC_sync_margin=0`**（配 `CpuTscSync`）；触控板用 `-vgpio-mtp-allow-irq`（GPIO 中断）——2026-12-19 修复版重编后四份 EFI 统一，见 §3.8；**2026-12-22 起 26 两份（`EFI-Tahoe-78WW`、`EFI-Tahoe-83WW`）都追加 `nvrmtgp=1 nvrmgps=1 nvrmnvpcf=1`（配新增 `NMTrust.kext`，见 §12 变更记录）；83WW 的仓库版与测试版已同步**）

| 只在 26 上需要的参数 | 为什么 |
| --- | --- |
| `gfxrst=4` | 装了 WhateverGreen 就必须加，否则 WEG 的开机画面拷贝会读到已释放内存 → panic |
| `-ibtcompatbeta` | macOS 26 上用 Intel 蓝牙必须加（Dortania 明确写的） |
| `-btlfxa2dpcheck` | 启用 `BlueToolFixup` **FixA2DP** 的 A2DP 快连门控补丁（26 原来用的 BE200 实验版 `-btlfxbe200key` 已替换，两者只能二选一） |
| （不加）`-nmhdaoff` | 只关 `NMHDA`（Lilu 插件），**对 macOS 26 的 `NMXAudio.kext` 无效**；加了只会丢 HDMI 音频，所以默认不加 |

> **2026-10-31 蓝牙改动（26 包）**：`EFI-Tahoe-78WW/` 的 `BlueToolFixup` 从「BE200 stored-key 实验版（`-btlfxbe200key`，39,808 B）」换成「**FixA2DP 2.7.3（`-btlfxa2dpcheck`，42,464 B）**」，解决 AirPods 连上没声；
> 代价是丢掉 BE200 stored-key 那条实验补丁。回滚：把 `BlueToolFixup.kext` 换回旧版并把参数换回 `-btlfxbe200key`（仓库外的备份：`EFI/_backup-bluetooth/BlueToolFixup-BE200-Darwin25-20261016.kext`）。

| 参数 | 作用 |
| --- | --- |
| `-v` | 详细日志（**默认已去掉**，2026-11-09：去掉后开机明显变快）；排错时临时加回 |
| `keepsyms=1` | panic 时保留符号 |
| `-vgpio-mtp-allow-irq` | **四份 EFI 都在用**（2026-12-19 起）：允许 VoodooGPIO MeteorPoint 走 GPIO 中断，触控板为中断模式 |
| `-vi2c-force-polling` | 已不再添加。只用于临时停用中断（去掉 `-vgpio-mtp-allow-irq` 再加回它即回到轮询） |
| `nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsnosmooth` | NullMoth NVIDIA 帧缓冲/加速相关；未装驱动时无影响 |
| `nvrmacpibl=1` | 让 NVKMS 自己注册内屏背光，**亮度滑块与亮度键恢复**；只在装了 NullMoth 驱动时生效。若加完卡在 GPU 启动阶段，删掉它 |
| `nvrmtgp=1 nvrmgps=1 nvrmnvpcf=1` | **26 的两份（2026-12-22 NullMoth 1401 起，78WW + 83WW）**：GPU TGP / GSP / NVPCF 实验开关，由 1401 安装时写入；配套 `NMTrust.kext`（Darwin 25）。15 两份没有 |
| `itlwm_he=1` | **四份 EFI 都不再使用**：新驱动默认开 HE / 802.11ax；旧的 15.2 驱动或回退旧包时才可能需要加回 |
| `-itlawdl` | **15 的两份 + 26-83WW 有**：打开 AWDL（隔空投送 / 随航 / 手机镜像）。Mac 发现 iPhone、个人热点、空间音频均已可用；**传输仅 iPhone → Mac**，实测约 1 MB/s；不想要就删掉 |
| `-itlawdlcoex` | 可选：联网时做隔空传输会暂停主网 STA 发送让隔空全速（默认关，不加就是分层时分复用、保主网不断流） |
| `-lnlusb4_off` | 可选：完全关闭 `LNLUSB4.kext`（雷电 4/USB4 驱动），出问题时临时加 |
| `TSC_sync_margin=0` | **26 的两份都带**（新驱动配套）；`CpuTscSync.kext` 四份都启用。15 的两份不带 |
| `amfi_get_out_of_my_way=0x1 amfi=0x80` | AMFI 放行，配合 AMFIPass 加载未签名 kext |
| `ipc_control_port_options=0` | 规避部分 IPC 限制 |
| `alcid=13` | AppleALC 使用 layout 13 |
| `alcverbs=1` | 启用 AppleALC 共享 DAC 的 verb hook（**声卡修复必需，别删**，否则 pin14 的音量/静音镜像不工作） |
| `-btlfxa2dpcheck` | 启用 **BlueToolFixup FixA2DP** 的 A2DP 会话恢复补丁（蓝牙耳机放歌没声/断一下就没声）；删掉则退回原版行为 |

---

## 8. 为什么开机可能黑屏 ~98 秒

内屏由独显输出。NullMoth 驱动把内屏接起来的过程没有任何东西往控制台打印，画面就停在最后几行（`VoodooI2C…` / `Notification consumer published…` 之类）。

**没装 NVIDIA 驱动时的实际表现（2026-10-31 在 macOS 26 上实测）**：系统**能进桌面**，但画面只有 **约 1–3 FPS** —— 鼠标要拖很久才动，窗口几乎画不出来。原因是此时只有固件/旧帧缓冲在推像素，没有 GPU 加速。装上 NullMoth 驱动后恢复正常帧率。

所以在 26 上"能进系统但卡成幻灯片"不是 EFI 配错了，而是**还没装显卡驱动**；在 15 上同理（只是 15 那套软件渲染略好一点）。

---

## 9. 已知限制

- 只针对 **83F5 + ALC287 + 双 AW88399 + BE200**；其他 Legion 型号、其他 codec、其他功放拓扑不要直接套用。
- **Wi-Fi 的限制**：**WPA3-Personal（SAE）已实测可用，但要求 AP 支持 H2E**（驱动默认 H2E-only；只支持 HnP 的 AP 连不上，可退回 WPA2）。**macOS 15 不支持 Wi-Fi 7（EHT/802.11be）；26 上 EHT/MLO 仍为公测、未实测**。6 GHz 关联仍待现场验证。**隔空投送是尝鲜功能**：15 的两份与 **26-83WW** 支持（Mac 发现 iPhone、可连个人热点、支持空间音频；实测约 **1 MB/s**，**传输仅 iPhone → Mac**、建议 2.4 GHz）；**26-78WW 没有**。四份 EFI 都已不需要 `itlwm_he=1`（新驱动默认开 HE）。
- **雷电 4 / USB4**：四份 EFI 都已内置 `LNLUSB4.kext`；**83WW 已实测可用，78WW 尚未实测**（已装入但不保证可用；验证方法见 §3.7；出问题用 `-lnlusb4_off` 关闭）。插线前确认 BIOS 的 Thunderbolt Security Level = No Security 或 SL1。
- **蓝牙 A2DP**：补丁版 `BlueToolFixup` 依赖 `-btlfxa2dpcheck` 才生效；`IntelBluetoothFirmware` 保持原版；**四份 EFI 都必须禁用 `IntelBTPatcher`**（与新 BlueToolFixup 的 bluetoothd 补丁冲突）。
- 3.5 mm 耳机口、HDMI/DP 音频、睡眠/唤醒、摄像头、长时间播放未做本版验证。
- `AW88399Driver.kext` 与 `AppleALC.kext` 来自同型号 macOS 26 构建；Mach-O 没有版本下限，`LSMinimumSystemVersion = 26.0` 不影响在 15.8 上加载。若系统大版本更新后失效，需要按源码重编到对应 SDK。
- `DSDT.aml` 是整机补丁表，同型号可复用，但**不同 BIOS 版本可能有差异**；**BIOS 78WW / 83WW 都能用，但必须配对应的 EFI**：78WW 用 `EFI-*-78WW/`，83WW 用 `EFI-*-83WW/`（83WW 的 ACPI 配方不同，详见第 6 节与 [docs/BIOS-VERSIONS.md](BIOS-VERSIONS.md)）；混用会开不了机。
- USB 上限：本机两个 xHCI（`XHC2` PCH 主控、`TXHC` USB4）端口数超过 macOS 每控制器 15 个的额度，配置里 `XhciPortLimit = true`：本机 XHCI / XHC2 各映射 24 口，超过 macOS 的 15 口上限；OpenCore **0.9.3 及以后**该补丁是重新实现的版本（本机 1.0.8），所以要用 `true` 才能枚举全部端口。

---

## 10. NVIDIA（NullMoth，当前 3.0）

本 EFI **不包含** NVIDIA 内核驱动；只保留 NullMoth 相关 boot-args、`NullMothSafe.efi` 两个入口和 dGPU 的 `acpi-wake-type` 属性。

驱动本体 `NVRM` / `NVAccel` / `NVRMFB` / `NVRMAGDC` 装在 `/Library/Extensions`，`NVMTLDriver` 在 `/Library/GPUBundles`，需要用 NullMoth 的安装器在目标系统上单独安装。

> **⚠️ 2.7.2 / 2.9 / 3.0 的已知副作用（声卡）**：这些版本的安装器都会额外往 `/Library/Extensions` 放一个 `NMXAudio.kext`，把 `SimpleHDA` 的 HDA 路径顶掉，表现为**最大音量爆音** + **AW88399 功放不工作、外放声音很小**。
> 处理：`sudo rm -rf /Library/Extensions/NMXAudio.kext && sudo kmutil install --update-all`，重启后声卡恢复正常；NVIDIA 的四个 kext 不受影响。
> **注意：`boot-args` 里的 `-nmhdaoff` 对它没用。** 那个参数只关 `NMHDA`（Lilu 插件，给 AppleHDA 补 NVIDIA HDA 设备 ID）；26 上的 `NMXAudio.kext` 是另一套东西——FreeBSD `snd_hda` 在 XNU 上的移植，**不是 Lilu 插件，不解析任何 Lilu 启动参数**。实测：加 `-nmhdaoff` 重启后声音依旧不正常，只有删掉 `/Library/Extensions/NMXAudio.kext` 才恢复。
>
> **所以 26 上必须删/阻止这个 kext**（下面是唯一可靠的做法）；如果以后想要 EFI 内的开关，需要 `Kernel>Block` 按它的 bundle id 屏蔽（`plutil -p /Library/Extensions/NMXAudio.kext/Contents/Info.plist | grep CFBundleIdentifier` 可查 id），或等上游给它加自己的开关。

`NullMothSafe.efi` 两个入口：

- `1401: Start once without NVIDIA driver`：本次启动不加载 NVIDIA 驱动（重启自动恢复）；
- `1401: Remove NVIDIA driver`：下次启动移除 NVIDIA 驱动。

声卡 / Wi-Fi 修复与 NVIDIA 完全独立。

> **内屏亮度也归 NVIDIA 驱动管**：本机内屏接在独显上，固件 DSDT 里只有一个空的 `_BCM` 桩，SSDT-PNLF 那套在这里没有意义。装上 NullMoth 驱动后，boot-args 里的 **`nvrmacpibl=1`** 会让 NVKMS 自己注册内屏背光，亮度滑块和亮度键就都能用（摘掉这个参数则滑块变灰）。如果加了它之后开机卡在 GPU 启动阶段，把它删掉即可——NullMoth 只在带这个参数时才去读 GPU 的 `_DSM`/`_DOD`。

---

## 11. 换机器 / 外传前必读

1. **三码**：`SystemSerialNumber` / `MLB` / `SystemUUID` / `ROM` 是每台机器的身份，第二台机器必须重新生成，否则两台同码会撞 Apple 服务。
2. **`DSDT.aml`** 是本机固件转储（`LENOVO CB-01`，DSDT 671,581 字节），SSDT 里写死了 `\_SB.PC02.I2C1`（GXTP5100 触摸板）、`\_SB.PC00.LPCB.PS2K`（PNP0303）、`\_SB.GPI0`、`\_SB.PC02.I2C2.SPKR`（功放）这些路径，9 条 ACPI Patch 也是按这份 DSDT 的字节特征做的；**同型号同 BIOS 版本**才成立。
3. **`UTBMap.kext`** 按这块板子的物理口映射（XHCI 24 口 / XHC2 24 口 / TXHC 3 口），换机器要重新映射（USBToolBox）。
4. **`csr-active-config = 0x0A43`** 与 `amfi` 放宽参数会降低系统安全性，请知悉；`Misc>Debug` / `AppleDebugLog` 是排错档，日常可以关掉。

---

## 12. 更新记录

- **2026-10-14** 初版：Y9000P 2025（U9-275HX）OpenCore EFI，三份变体（带/不带 NVIDIA 驱动修改项），声卡 layout 13 可用但外放音量偏小。
- **2026-10-16**：BE200 无线网卡打通（当时方案：`IOSkywalkFamily` + `IO80211FamilyLegacy` + `AirportItlwm` Ventura 二进制 + **OCLP-Mod 3.1.9 根补丁**）；同时确认 `XhciPortLimit = true` 解决左侧 USB 口识别问题。
- **2026-10-27 v1.0（本版）**：
  - **Wi-Fi 改为原生** `AirportItlwm-Sequoia-BE200 2.4.0`，**彻底移除 OCLP 依赖**（不再需要根补丁与 IOSkywalk 回移植）；
  - **外放修复**：`AW88399Driver 0.2` + 双 I2C 资源 `VoodooI2C` + `AppleALC 1.9.8` 共享 DAC，高音/低音同时工作；
  - **内屏亮度恢复**：boot-args 增加 `nvrmacpibl=1`，由 NullMoth 的 NVKMS 注册内屏背光（需装 NVIDIA 驱动），亮度滑块与亮度键可用；
  - 修正 HDEF `layout-id` 的 8 字节 ASCII 写法错误；
  - 仓库重构为**单一 EFI**，删除旧的三份变体与 OCLP 相关文件，补齐文档与 `tools/check-audio.sh`；
  - 清空 SMBIOS 三码，便于外传。
- **2026-10-27 晚 — Wi-Fi 驱动升级到 `_FIX3_20261027`**：
  - 换入新的 `AirportItlwm-Sequoia-BE200.kext`（2.4.0 `_FIX3_20261027`），**修复 Wi-Fi 6 连接不稳**：四次握手末包发送与装钥时序、离网时旧状态请求仍在执行；
  - boot-args 增加 **`itlwm_he=1`**，打开 HE / 802.11ax（Wi-Fi 6 / 6 GHz 能力集）；
  - 保留 6 GHz 被动扫描与结果上报（实际 6 GHz 关联尚未验证）。
- **2026-10-29 — Wi-Fi `_FIX18_20261029` + 蓝牙 A2DP 修复**：
  - Wi-Fi 换入 **2.4.0 `_FIX18_20261029`**：6 GHz 扫描/信道映射与自动候选、断连时不再整卡重启、扫描期误判修复、连接状态上报、监管域处理、SAE 重复帧 + H2E（当时 WPA3 实测仍不可用；**已由 2026-10-30 的 Fix22 修复**，见下条）；
  - 蓝牙换入 **`BlueToolFixup 2.7.3 FixA2DP`**（hexxyan 补丁版），boot-args 增加 **`-btlfxa2dpcheck`**，修 AirPods 等设备「能连上、放歌没声 / 断一下就没声」；
  - `Kernel>Add` 里 BlueToolFixup 的 `MinKernel` 调整为 `19.0.0`（与补丁包建议一致），条目本身不变。
- **2026-10-30 — Wi-Fi `_FIX22_20261030`：WPA3-Personal（SAE）实测可用**：
  - 换入 **2.4.0 `_FIX22_20261030`**：WPA3 默认 **H2E-only** 并可连上；修正 **AP RSNXE 保存与四次握手校验**（不再要求 AP 能力字节等于本机写死值）；SAE 主机测试；
  - MLO 关联请求长度 / 附属链路响应偏移 / 共享 AID 修正；PHY 频段比较补上 6 GHz；EHT 按协议校验 80/160/320 MHz 打孔位图；
  - 6 GHz 信道按固件与真实监管域裁剪（不建议伪造地区）；
  - **WPA2-Personal / WPA2-Enterprise 仍然可用**；只支持 HnP 的老 WPA3 路由器仍连不上（HnP 为默认不编译的实验路径）。

---

- **2026-10-31 — 拆成 15 / 26 两份 EFI，Wi-Fi 升到 `_FIX24_20261030`**（当晚又升到 `_FIX26_20261031`，见下条）：
  - 仓库结构改为 `EFI-Sequoia-78WW/`（macOS 15）+ `EFI-Tahoe-78WW/`（macOS 26）；两份的 ACPI / Booter / DeviceProperties / USB 图 / SMBIOS 完全一致，只有 **Wi-Fi、蓝牙、声卡（AppleHDA）这几组 kext 和 boot-args 按系统版本不同**；
  - **macOS 26 实测可以进桌面**：未装 NVIDIA 驱动时约 **1–3 FPS**（软件帧缓冲），装完 NullMoth 驱动正常；详见 [README-macOS26-Tahoe.md](../README-macOS26-Tahoe.md)；
  - Wi-Fi 两套都换到 **2.4.0 `_FIX24_20261030`**（`AirportItlwm-Sequoia-BE200` / `AirportItlwm-Tahoe-BE200`）：国家码/监管域优先级与授权状态、RNR→6 GHz 定向探测、多链路信道与带宽校验、关闭 Wi-Fi 后的 RX 中断队列；
  - **明确：macOS 15 不支持 Wi-Fi 7（EHT/802.11be）**，驱动只到 802.11ax；26 上 EHT/MLO 仍为公测、未实测；
  - 两份 EFI 的 `Misc > Debug` 默认关闭（`Target=0`）；要抓 `OC\Logs` 日志时把 `Target=67`、`DisplayLevel=2147483650`、`AppleDebug/ApplePanic=true` 打开。

---

- **2026-10-31 晚 — Wi-Fi 升到 `_FIX26_20261031`（两份 EFI 同步）**：
  - 修「能关联、认证过，但链路不建立 / 拿不到 IP」的**端口授权**问题；
  - RX 状态校验拒绝全 1 读数、直通模式只解析固件实际写入的数据；
  - 关联态扫描的离/回主信道时长成对下发；接受 Cisco/Apple **Fast Lane**；高带宽信道块非法时自动 160→80→40→20 降带宽；
  - 继承 BA 计时器、MPDU 边界、国家码以固件为准、6 GHz 主动通知重读、后台扫描只扫 PSC、连接前结清扫描、密钥安装排队、保护性解除关联帧、默认关省电；
  - **Wi-Fi 7（EHT/MLO）仍为公测**，15 依旧不支持 Wi-Fi 7。

---

- **2026-11-02 — BIOS 83WW 回归记录（重要）**：
  - 实测把 BIOS 升到 **83WW** 后：**内建 I2C 触控板消失**、**雷电口只剩 USB 2.0**，且开机刷 `\_SB.UBTC._INI` / `AE_NOT_FOUND` 一串错误、几十秒才进桌面；
  - 根因：83WW 固件把 `Device (PC02)` 包在 `If (PCHA)` 里，macOS 侧 `PCHA` 读 0 → `\_SB.PC02` 不加载 → `\_SB.PC02.I2C1.TPD0` 不存在；雷电 SS 通道同样没起来；
  - 试过三种修法（拆 `If (PCHA)` / 离线预打补丁 DSDT / 在 `\_SB.PC02.I2C1` 下自建 `TPD1`），全部卡在 `\_SB.UBTC._INI`（`AE_NOT_FOUND` 连锁），**确认 EFI 侧无解**；
  - **回退 78WW 后触控板与雷电 USB 3.2 均恢复**，与 `UTBMap` 版本无关；
  - 文档同步：README 第 6 节、`docs/INSTALL.md`、`docs/TROUBLESHOOTING.md`（新增 1.0 节）、`docs/EFI-DETAILS.md`。

---

- **2026-11-01/02 — Wi-Fi 升到 `_FIX29_20261101`（两份 EFI 同步）**：
  - **6 GHz SSID**：从 Multiple BSSID profile 里解析名字，按 BSSID 逐条发布（此前 6 GHz 网络一直"没名字"）；支持 RNR 声明的 BSSID；
  - SSID 六种解析状态分开记录；每条 profile 使用自己的 IE/RSN/能力字段；6 GHz 关联强制 MFPC/MFPR；
  - 扫描完成通知按批次归属、接收计数前移、FCS/IE 长度一次算清；CI 增加主机测试；
  - 继承 Fix26–Fix28 的端口授权、换网切换、6 GHz 监管、WPA3/PMF 装钥失败上报等修复。

---

- **2026-11-06 — 记录 NullMoth 2.7.2 与声卡的冲突**：
  - 升级 NVIDIA 驱动到 **2.7.2** 后，安装器会放入 `NMXAudio.kext` 并顶掉 `SimpleHDA` 的 HDA 路径；
  - 症状：**最大音量爆音**、**AW88399 功放不生效、外放声音过小**；
  - 处理：`sudo rm -rf /Library/Extensions/NMXAudio.kext && sudo kmutil install --update-all`，重启即可恢复；不影响 NVIDIA 的 `NVRM`/`NVAccel`/`NVRMFB`/`NVRMAGDC`；
  - 文档同步：README 第 3.2 / 第 10 节、`docs/TROUBLESHOOTING.md`、`docs/INSTALL.md`、`docs/AUDIO-AW88399.md`。

---

- **2026-11-06 — 更正：`-nmhdaoff` 对 `NMXAudio.kext` 无效，已在 EFI 中移除**：
  - 一度以为加 `-nmhdaoff` 就能让 `SimpleHDA` 拿回 HDA 路径，实测**无效**：该参数是 `NMHDA`（Lilu 插件）的开关，而 macOS 26 上顶掉声卡的是 `NMXAudio.kext`（FreeBSD `snd_hda` 的 XNU 移植，非 Lilu 插件，不解析 Lilu 参数）；
  - 已把 `-nmhdaoff` 从 `EFI-Tahoe-78WW/` 的 `boot-args` 移除（留着只会白丢 NVIDIA HDMI/DP 音频）；
  - **26 上的可靠做法仍是删除/阻止 `/Library/Extensions/NMXAudio.kext`**：`sudo rm -rf /Library/Extensions/NMXAudio.kext && sudo kmutil install --update-all`，重启后恢复（每次更新 NVIDIA 驱动后需复查）；
  - 影响对照：外放/耳机（ALC287 + 双 AW88399，layout 13）正常；NVIDIA HDMI/DP 音频可用（NMHDA 保留启用）；显卡/亮度/Wi-Fi/蓝牙不受影响。

---

- **2026-11-09 — 拆出 83WW 专用 EFI（`EFI-Tahoe-83WW/`）**：
  - 78WW 的 `If (PCHA)` 块里包着 `UBTC`/`UCM`/`UCH`/`UBST`/`DGPB`/`DGPS`，拆开后 `_INI` 找不到 `UBSC` 等依赖 → `AE_NOT_FOUND` 连锁；**同一套补丁在 78WW 上实测开不了机**；
  - 83WW 上可用的写法：**不加载 DSDT**，`ACPI>Delete` 掉 856 字节 APIC 后加 `APIC-CPU24.aml`，并打两条 PC02 补丁（`a04e2f92…` 与 `a08e7716…`），`UTBMap` 的 `TXHC` 补 5 口；
  - 新目录 `EFI-Tahoe-83WW/EFI`：在上述基础上**去掉核显相关**（`XeGfxIntelFB`、`SSDT-DGPU-HYB`、`-nmintelfboff`），保留蓝牙 A2DP、`Kernel>Block`、`NullMothSafe` 工具、`MacBookPro16,2`；boot-args 追加 `TSC_sync_margin=0`；
  - **2026-11-09 在 83WW 上实测通过**：进桌面、内建触控板、雷电口 USB 3.2 均正常；
  - 文档：README 顶部/§4/§5/§6、新增 [docs/BIOS-VERSIONS.md](BIOS-VERSIONS.md)、`docs/INSTALL.md`、`docs/EFI-DETAILS.md`、`docs/TROUBLESHOOTING.md`、`docs/CHANGELOG.md`。

---

- **2026-11-09 — 三份 EFI 默认去掉 `-v`（静默启动，开机变快）**：
  - 实测同一份 83WW EFI，只去掉 `-v` 其它不变，**开机速度明显提升**（verbose 阶段逐行渲染文字本身很耗时）；
  - `EFI-Sequoia-78WW/`、`EFI-Tahoe-78WW/`、`EFI-Tahoe-83WW/` 三份的 `boot-args` 全部移除 `-v`，其余参数不动（`keepsyms=1` 保留）；
  - 排错时再加回 `-v` 即可；文档里的启动参数块同步更新。

---

- **2026-11-09 — Wi-Fi 升到 `_FIX31_20261109`（三份 EFI 同步）**：
  - 三份 EFI 的 Wi-Fi kext 全部换到 **2.4.0 `_FIX31_20261109`**（15 用 Sequoia 构建，26 两份用 Tahoe 构建，两者 sha 不同）；
  - 主要修复：**Wi-Fi 7 MLO 加入不再崩固件**、加入 MLD 时索取全部 link、6 GHz 的 WPA3-only link 与 WPA2/WPA3 link 并用、WPA2/WPA3 过渡网络接受 SHA256-PSK、**修掉 Fix30 的 5 GHz 高负载掉线**（A-MSDU 发送方式）；
  - 保留 Fix30（A-MSDU 聚合、320 MHz、TID-to-link）与 Fix29（6 GHz SSID / Multiple-BSSID）的改动；
  - `itlwm_he=1` 仍是 HE/Wi-Fi 6 的前提；WPA3 仍默认 H2E-only。

---

- **2026-11-16 — 新增 `EFI-Sequoia-83WW/`（macOS 15 + BIOS 83WW）**：
  - 背景：**BIOS 83WW + macOS 26 + 未装 NVIDIA 驱动 = 黑屏只剩光标**（26 上没有可用的合成后端），而 15 上通用帧缓冲仍然可用；
  - 新目录 = `EFI-Sequoia-78WW/` 的 kext/boot-args + **83WW 的 ACPI 配方**（不加载 DSDT、`APIC-CPU24.aml`、替换 856 字节 APIC、两条 `PC02` 补丁）+ 83WW 的 `UTBMap`（`TXHC` 5 口）+ `TSC_sync_margin=0`；
  - **2026-11-16 实测**：BIOS 83WW + macOS 15 进桌面（1–3 FPS），触控板、雷电口可用；
  - 仓库四份 EFI 的目录名统一为 `EFI-<系统>-<BIOS>`（`EFI-Sequoia-78WW` / `EFI-Sequoia-83WW` / `EFI-Tahoe-78WW` / `EFI-Tahoe-83WW`），文档引用同步。

---

- **2026-11-17 — 新增 `finish-setup.sh`：26 没驱动时跳过设置界面**：
  - 现象：26 全新安装、未装 NVIDIA 驱动时，语言选择 / Setup Assistant 画不出来（黑屏 + 光标），而驱动只能在系统跑起来之后装；
  - 脚本在 Recovery 里建管理员账号（UID 501）+ 家目录 + 自动登录（`kcpassword`）+ `.AppleSetupDone`，重启后直接进桌面（仍 1–3 FPS），在那里用 1401 Mac app 装驱动；
  - 对已有账号 / 已 `.AppleSetupDone` 的系统直接退出；`dscl` 失败会回滚；
  - 位置：仓库根 `finish-setup.sh`，`EFI-Tahoe-83WW/EFI/` 与 `EFI-Sequoia-83WW/EFI/` 里各放一份（拷到 ESP 后可直接在 Recovery 里跑）；
  - **2026-11-17 实测**：BIOS 83WW + macOS 26 可用。

---

- **2026-11-20 — 15 的两份换上「隔空投送尝鲜版」Wi-Fi 驱动**：
  - `AirportItlwm-Sequoia-BE200.kext` → **`AirportItlwm.kext`**（Eric-AirportItlwm 社区测试 `1a8d398`，2.4.0 Debug）；`Kernel > Add` 条目同步改名，`MinKernel 24.2.0` / `MaxKernel 24.99.99`；
  - boot-args：**移除 `itlwm_he=1`**（新驱动默认开 HE），**新增 `-itlawdl`**（打开 AWDL）；不加 `-itlawdlllw`（AWDL 低延迟，曾出 `wifip2pd` 内核 panic），不加 `-itlawdlstanding`；
  - **能力边界（实测）**：隔空投送**只支持 iPhone → Mac**；ROC 模式 2.4 GHz 约 **60 KB/s**；**必须 2.4 GHz**（5 GHz 主站下搜不到设备）；有时要关开一次 Wi-Fi 才被 iPhone 扫到；Mac → iPhone 会停在 `SYN_SENT`；
  - 26 的两份不变（仍是 `AirportItlwm-Tahoe-BE200`，没有隔空投送）；
  - 文档：README §2 / §3.1 / §7 / §9 / §12、`docs/CHANGELOG.md`、`docs/EFI-DETAILS.md`。

---

- **2026-11-21 — 蓝牙 / CPU 拓扑 / 启动参数在四份 EFI 上统一**：
  - **蓝牙**：`IntelBluetoothFirmware` 升到 **2.5.1**，`BlueToolFixup` 换成 2026-11-21 构建（仍认 `-btlfxa2dpcheck`），并把它在 `Kernel > Add` 里排到 `IntelBTPatcher` / `IntelBluetoothFirmware` 之后；15 的两份已完成，26 的两份本来就用 2.5.1 + Tahoe 版 patcher；
  - **CPU**：`CpuTopologyRebuild` **四份都启用**（此前 26 的两份是关闭的）；`CpuTscSync` 四份都保留；
  - **启动参数**：`TSC_sync_margin=0` 从四份移除（26-83WW 原本带、26-78WW 短暂补上后又移除）；现在四份 boot-args 只剩系统和功能相关的参数；
  - **USB**：`XhciPortLimit` 短暂改为 `0` 后**改回 `true`**——本机 OpenCore **1.0.8**（≥ 0.9.3，补丁是重新实现的版本），而 XHCI / XHC2 各映射 24 口，超了 macOS 的 15 口上限，必须开着才能全枚举；
  - **文档**：README §1/§2/§7/§9、`docs/BIOS-VERSIONS.md`、`docs/EFI-DETAILS.md`、`docs/CHANGELOG.md` 同步；四个发布包与 full 快照于同日重打。

---

- **2026-11-29 — 15 的两份换 Wi-Fi `ac9f096` + 蓝牙 2.7.5，隔空投送提速**：
  - 驱动 `AirportItlwm.kext` 换到 **`ac9f096`**（2.4.0 Debug），`MinKernel 24.4.0` → **需要 macOS 15.4+**；
  - 驱动侧：AWDL 只用 Skywalk 数据面、**移除旧 BSD 回退**、不再阻止系统附着 `awdl0`、收包时做 IPv6 邻居记录、恢复首次发现扫描的共享处理；
  - **速度明显提升**（早期 ROC 2.4 GHz 约 60 KB/s），但**仍然只是单向：iPhone → Mac**，Mac → iPhone 仍停在 `SYN_SENT`；
  - 蓝牙 `BlueToolFixup` 换到 **2.7.5 Debug**（仍认 `-btlfxa2dpcheck`），26 的两份保持 2.7.3 FixA2DP；
  - boot-args：15 的两份保持 `-itlawdl`，**已移除 `-v`**，也不加 `-itlawdlllw` / `-itlawdlstanding`。

---

- **2026-12-06 — 15 的两份换 Wi-Fi `1b9ae698` + Eric 蓝牙，隔空投送/热点/空间音频可用**：
  - Wi-Fi：`AirportItlwm.kext` → **`1b9ae698`（x86_64 构建，20,599,968 B）**，`MinKernel 24.4.0`（需 15.4+）；
  - 蓝牙：`BlueToolFixup` → **Eric 20261206 构建**（2.7.3，85,744 B），默认开启本地钥匙串 / IRK 列表 / **空间音频与头部追踪**；
  - **`IntelBTPatcher` 在 15 的两份里被禁用**——新版 BlueToolFixup 的 bluetoothd 补丁与它冲突；`IntelBluetoothFirmware` 保留；
  - 能力变化：**Mac 端发现 iPhone 已修复**（双向发现）、**可连接 iPhone 个人热点**、**空间音频可用**；隔空投送实测速率约 **1 MB/s**（早期约 60 KB/s），但传输仍以 iPhone → Mac 为主；
  - boot-args：保持 `-itlawdl`（可选 `-itlawdlcoex`），**不含 `-v`**；`-itlawdlllw` / `-itlawdlstanding` 在这版驱动里已不存在。

---

- **2026-12-06（二）— 26-83WW 换 Eric Wi-Fi / 蓝牙：新增隔空投送与空间音频**：
  - Wi-Fi：`AirportItlwm-Tahoe-BE200.kext` → **`AirportItlwm.kext`**（`eb65366d…`，20,173,000 B），`MinKernel 25.4.0 / MaxKernel 25.99.99`；**26 的两份（78WW 与 83WW）都已换**；
  - 蓝牙：FixA2DP → **Eric `1e578f0`**（2.7.3，84,600 B），默认开启本地钥匙串 / IRK 列表 / **AirPods 空间音频**；
  - **`IntelBTPatcher-BE200-25x` 禁用**（与新 BlueToolFixup 的 bluetoothd 补丁冲突）；`IntelBluetoothFirmware-2.5.1` 保留；
  - boot-args：**加 `-itlawdl`**（隔空投送）、**加 `TSC_sync_margin=0`**、**去掉 `itlwm_he=1`**（新驱动默认开 HE）、**不带 `-v`**；
  - 能力：**隔空投送（仅 iPhone → Mac）**、**空间音频**；Mac 发现 iPhone 可用；
  - `EFI-Tahoe-78WW` 的第一个提交只改了 83WW，随后同日把 78WW 也换成了同一套驱动与 boot-args。

---

- **2026-12-08 — CPU 性能与电源管理调整（四份 EFI 同步）**：
  - `AppleXcpmForceBoost` **改为 `false`**：不再强制满睿频，避免 55 W 机器持续发热撞温度墙后降频；
  - SMBIOS 从 `MacBookPro16,2`（4 核 28 W 级）换成 **`MacBookPro16,4`**（16" 2019，8 核 45 W），电源表更贴近 24 核；
  - `SSDT-PLUG-ALT.aml` 从 48 个 `C0xx` 对象收敛到 **24 个**，只声明真实处理器；
  - 实测 `MacBookPro16,1` 与 `16,4` **无性能差别**；换机型后需重新生成三码；
  - 详见 §3.5。

---

- **2026-12-09 — 四份 EFI 内置 `LegionCpuPower.kext` 0.4.2（解锁 30 W 功耗墙）**：
  - 来源 [watchthelight-labs/WTLLegionCpuPower](https://github.com/watchthelight-labs/WTLLegionCpuPower)（ISC，v0.4.2）；
  - 修两件事：**MCHBAR 隐藏的 30 W package 功耗墙**（把 MSR `0x610` 的 120/168 W 抄进 MCHBAR）+ **HWP 单位错配**（P 核 3.3 GHz / E 核 3.8 GHz 封顶）；
  - 作者同 CPU 实测：1 线程 +33~37 %、8 线程 +39 %、24 线程 +57 %；
  - 15 的两份 `MinKernel 24.0.0`、26 的两份 `25.0.0`；均在 `Kernel > Add` 里紧跟 `Lilu`；
  - **15 上只有功耗墙那半边生效**（HWP 修复需要 Darwin 25 的内核符号）；
  - 排错开关：`-legioncpunohwp` / `-legioncpunopl` / `-legioncpunofan` / `-legioncpuoff`；详见 §3.6。

---

- **2026-12-14 — 雷电 4 / USB4 实测可用（`LNLUSB4.kext`）；26-83WW Wi-Fi 换 `e66b96b1`**：
  - 新增 `LNLUSB4.kext`（0.7.2，`e1c7f1bc…`，137,384 B；移植自 [yuanshuai2017/LNLUSB4](https://github.com/yuanshuai2017/LNLUSB4)，`IOPCIMatch` 加 `0x7ec28086`，TRP 映射 `0x7ec4/0x7ec5`）；
  - 加到 `EFI-Sequoia-83WW` 与 `EFI-Tahoe-83WW`（`MinKernel 24.0.0` / `25.0.0`，`Arch x86_64`）；
  - 实测 **83WW + macOS 15 / 26**：雷电口识别为 USB4/雷电 4，40 Gbps 双通道 + PCIe 隧道可用；`-lnlusb4_off` 可完全关闭；
  - 26-83WW 的 `AirportItlwm` 从 `eb65366d` 换到 **`e66b96b1`**（25,050,584 B，2026-12-09 构建）；
  - 同日稍后 `EFI-*-78WW` 两份也装入同一份 `LNLUSB4.kext`（`MinKernel 24.0.0` / `25.0.0`），**未在 78WW 上实测**。

---

- **2026-12-19 — 26 的两份同步测试版：新 BE200 `44ff4705` + 蓝牙 2.8.1；触控板中断套件试装后已回退**：
  - **Wi-Fi**：两份 `AirportItlwm.kext` → **`44ff4705…`**（25,085,648 B，20261216-80b82f201 构建）；
  - **蓝牙**：两份 `BlueToolFixup.kext` → **2.8.1 Debug**（`ebbbb396…`，86,160 B，构建 `84ee03a`）；`IntelBTPatcher` 仍禁用；
  - **触控板**：曾整套换用 TouchpadInterrupt-20261214（`SSDT-TPDG.aml` + 新 VoodooI2C/VoodooGPIO/VoodooI2CHID + `-vgpio-mtp-allow-irq`）。实测新 `VoodooI2C` 缺 dual-resource 补丁 → **外放单声道**；换回补丁版核心的混合方案 → **一用触控板就卡死**。**已整套回退**到 2026-12-14 之前的版本（`VoodooI2C 231c3ff0…` + `VoodooI2CHID 1ba930b0…` + 旧插件 + `-vi2c-force-polling`，移除 `SSDT-TPDG.aml`），详见 §3.8；
  - 15 的两份未动。

---

- **2026-12-19（续）— 修复版 `VoodooI2C` 重编成功并实测通过：四份 EFI + 两份测试 EFI 全部换用「触控板 GPIO 中断 + 双功放立体声」**：
  - 核心二进制 `VoodooI2C` → **`319796d7…`（149,176 B）**：`feat/meteor-point-s` `0ba1a67` + `0001-dual-resources-and-arrow-lake.patch` 重编（build 于 `VoodooI2C-fixed-20261219`）；
  - `VoodooI2C.kext` 换成修复版包内的整套（新 Info.plist + 插件 `VoodooGPIO 05f058ee…`/`VoodooI2CServices 18f87186…`/`VoodooInput 1df71152…`）；`VoodooI2CHID.kext` → `af6d3352…`；
  - `ACPI/SSDT-TPDG.aml`（`3a943576…`）加入四份 EFI 的 `ACPI` 目录与 `ACPI > Add`；
  - boot-args（四份）：去掉 `-vi2c-force-polling`，加 `-vgpio-mtp-allow-irq`；
  - **实测通过**：`InputSource = Interrupt`、`InterruptResetStatus = 0`；`SPKR` 两个 nub（`i2cResourceCount = 2`，52/53），两个 `AW88399Driver` 实例，左右声道正常；不再卡死；
  - 详见 §3.8。

---

## 13. 文档索引

- [EFI 细节](EFI-DETAILS.md)：ACPI、Kext、config 各段、Quirks、启动参数
- [声卡原理](AUDIO-AW88399.md)：ALC287 + AW88399 拓扑、Linux 对照、验证与排错
- [**macOS 26（Tahoe）EFI 说明**](../README-macOS26-Tahoe.md)：两份 EFI 的取舍、改动清单、装驱动顺序、排错
- [安装步骤](INSTALL.md)：BIOS、三码、复制 EFI、首次启动
- [**BIOS 版本对照**](BIOS-VERSIONS.md)：78WW / 83WW 各用哪份 EFI、差异与切换
- [故障排查](TROUBLESHOOTING.md)：启动、声卡、Wi-Fi、触摸板、NVIDIA
- [变更记录](CHANGELOG.md)
- [第三方组件](../THIRD-PARTY.md)

---

## 14. 致谢

- [Acidanthera](https://github.com/acidanthera)：OpenCore、Lilu、VirtualSMC、WhateverGreen、AppleALC、VoodooInput
- [VoodooI2C](https://github.com/VoodooI2C/VoodooI2C)：I2C 触摸板与设备 nub
- [Ersiter/Legion-ALC287-AW88399-macOS](https://github.com/Ersiter/Legion-ALC287-AW88399-macOS)：ALC287 共享 DAC 分支、AW88399Driver、双 I2C 资源补丁
- [**Ersiter**](https://github.com/Ersiter)：**BIOS 83WW 的修复方案**（`APIC-CPU24` 替换、`If (PCHA)` 的两层拆除即两条 PC02 补丁、`TXHC` 5 口 USB 映射）由他提供；本仓库的 `EFI-Tahoe-83WW/` 在其基础上整理（去掉核显部分、保留蓝牙 A2DP 等）
- [**Ersiter/AirportItlwm-BE200**](https://github.com/Ersiter/AirportItlwm-BE200)：BE200 原生 Wi-Fi 驱动（**内测分支**；本包 `2.4.0 _FIX31_20261109` 构建来源，尚未合并进上游主仓库）
- [OpenIntelWireless/itlwm](https://github.com/OpenIntelWireless/itlwm)：itlwm / AirportItlwm 上游项目
- [**watchthelight-labs / WTLLegionCpuPower**](https://github.com/watchthelight-labs/WTLLegionCpuPower)：**Legion 30 W 功耗墙 + HWP 单位修复**（`LegionCpuPower.kext` 0.4.2 来源，四份 EFI 已内置）；同一作者的 [WTLLegionOpenCore](https://github.com/watchthelight-labs/WTLLegionOpenCore)（15IAX10 同 CPU 参考 EFI）、[WTLI2CArrowLake](https://github.com/watchthelight-labs/WTLI2CArrowLake)、[WTLIntelGfx](https://github.com/watchthelight-labs/WTLIntelGfx)、[WTLNvidiaGfx](https://github.com/watchthelight-labs/WTLNvidiaGfx) 也是本项目的重要参考
- [**yuanshuai2017/LNLUSB4**](https://github.com/yuanshuai2017/LNLUSB4)：**雷电 4 / USB4 SW CM 驱动**（`LNLUSB4.kext` 0.7.2 来源；本仓库做了 Arrow Lake-HX 移植）
- NullMoth（当前 3.0，2.9 亦可）：NVIDIA 驱动与工具链（本包不含驱动）
- Linux 侧参考：[16iax10h-linux-sound-saga](https://github.com/nadimkobeissi/16iax10h-linux-sound-saga)、[作者博客](https://www.wsjj.top/archives/176)

---

## 15. 免责声明

EFI 与 ACPI 表会直接参与固件启动。请先备份原 EFI，并确认自己能通过 U 盘 / Windows / macOS Recovery 恢复。因使用本包造成的系统损坏、数据丢失或保修问题，作者不承担责任。
