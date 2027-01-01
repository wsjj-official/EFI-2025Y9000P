# EFI-Sequoia-83WW — macOS 15 Sequoia + BIOS 83WW

本目录用于 **macOS 15 + BIOS 83WW**。两份 plist 都已采用 [604 字节原厂 APIC 方案](../docs/BIOS-VERSIONS.md#apic604)，仅通过静态校验，尚未完成 macOS 15 实机启动验证。78WW 的原表与补丁独立维护。

BE200 使用 Sequoia 专用的 `AirportItlwm.kext`（2.4.0，Community Debug `_20270101-b3ae4406c`，27,997,472 B），加载范围为 Darwin 24.4.0–24.99.99；同时换用 BlueToolFixup 2.9.0 Release（115,848 B）。boot-args 默认 `-itlawdl -itlawdlcoex`。Tahoe 的驱动也显示 2.4.0，但二进制文件不同。

四份默认配置都允许加载 `IONDRVSupport`。如果 Tahoe 首次设置仍然黑屏，可以先安装 Sequoia。首次安装请用默认 `config.plist`，不要提前切换到显卡驱动备用配置。

## 用途（过渡站，不是最终形态）

1. 用这份 EFI 安装 / 引导 **macOS 15.8**；
2. 进桌面（慢，1–3 FPS，正常现象）；
3. 装 **NullMoth 2.9**（1401 app 或 `install.sh`），重启后恢复正常帧率；
4. 升级到 **macOS 26**；
5. 升级完**换回 [`EFI-Tahoe-83WW/`](../EFI-Tahoe-83WW/)**，并在 26 上**重跑一次 `install.sh`**
   （15 装的是 15 的 `NVAccel`，26 需要 26 的，否则"驱动加载成功但桌面全黑"）。

## 与 `EFI-Sequoia-78WW/` 的差异

| 项目 | `EFI-Sequoia-78WW/`（78WW） | 本目录（83WW） |
| --- | --- | --- |
| `ACPI > Add` | 原有 DSDT 和 10 张 SSDT | 11 张 SSDT，含 `SSDT-RHUB83.aml`，不注入 APIC 或 DSDT |
| `ACPI > Delete` | DMAR | DMAR 和一张 5466 字节的 CB-01 USB SSDT，保留原厂 APIC |
| `ACPI > Patch` | 9 条 | 12 条，含两条 PC02 补丁和 BAT0、AWAC 修复 |
| `UTBMap.kext` | 78WW 端口表 | **83WW 14 口映射**（`XHCI`/`XHC2` 各 14 项、`TXHC` 5 口），`XhciPortLimit=false`；与 Tahoe 83WW 相同，待 15 实机验证 |
| `boot-args` | 使用触控板 GPIO 中断，仅 `-itlawdl` | 同左，未设置 `TSC_sync_margin`；默认 `-itlawdl -itlawdlcoex` |
| `Kernel > Block` | 只有 `AppleEthernetRL` | 同左（**没有** `IONDRVSupport`，这是无驱动也能出画面的前提） |

其余（kext 集合、`Booter`/`UEFI` quirks、`DeviceProperties`、SMBIOS）与 `EFI-Sequoia-78WW/` 一致。

## 两个 config

| 文件 | `Kernel > Block` | 什么时候用 |
| --- | --- | --- |
| `config.plist` | 只有 `AppleEthernetRL` | **装驱动之前**（默认） |
| `config-with-driver.plist` | 多一条 `IONDRVSupport`（`Exclude`，`MinKernel 20.0.0`） | 装好驱动之后；出现"驱动在、画面黑/不刷新"时切过去 |

两份配置仅相差一条 `IONDRVSupport` 排除规则。已填写个人 SMBIOS 的用户请先备份当前配置，再将该规则添加到自己的 `Kernel > Block`，避免覆盖个人设置。仓库模板均使用空白三码。

## 验证（进系统后）

```sh
kmutil showloaded --list-only | grep -i nullmoth     # 装驱动后应有 4 条
system_profiler SPDisplaysDataType | head -20        # 装驱动后应出现 Metal: Supported
```
