# Lenovo Legion Y9000P IAX10H · OpenCore EFI

[English](README.md) · **简体中文**

适用于 **83F5** 主板，硬件为 Intel Core Ultra 9 275HX、NVIDIA RTX 5070 Ti Laptop 和 Intel BE200。使用 OpenCore 1.0.8，实测系统为 macOS 15.8 和 26.7。

## 选择 EFI

请同时核对 **macOS 版本和 BIOS 版本**。不同 BIOS 使用的 ACPI 表和 USB 映射不同，混用可能导致无法启动。

| macOS | BIOS 78WW | BIOS 83WW |
| --- | --- | --- |
| 15 Sequoia | [Sequoia · 78WW](EFI-Sequoia-78WW/EFI) | [Sequoia · 83WW](EFI-Sequoia-83WW/EFI) |
| 26 Tahoe | [Tahoe · 78WW](EFI-Tahoe-78WW/EFI) | [Tahoe · 83WW](EFI-Tahoe-83WW/EFI) |

> **83WW** · 两套 EFI 均已内置 [604 字节原厂 APIC 配置](docs/BIOS-VERSIONS.md#apic604)。Tahoe 26.7.3 已实机启动，Sequoia 仅通过静态检查。安装前请核对原始 ACPI，保留对应系统的驱动并备份原 EFI。

内置 Wi-Fi 驱动要求 Sequoia **15.4+** 或 Tahoe **26.4+**。

> **首次安装** · 选择对应系统和 BIOS 的 EFI，直接使用默认 `config.plist`。四份配置均允许加载 `IONDRVSupport`，供安装器和恢复环境显示画面。进入桌面后用 1401 安装 NVIDIA 驱动，按提示重启并保留它对启动配置的修改。未安装驱动时，Tahoe 的首次设置仍可能卡顿或黑屏，见 [Tahoe 指南](README-macOS26-Tahoe.md#first-install)。

## 快速安装

1. 备份当前可用的 EFI，准备一个能启动的恢复 U 盘。
2. 使用 UEFI 启动，内屏选择独显直连。关闭 Secure Boot 和 VT-d，Resizable BAR 保持默认。
3. 用 [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) 为 `MacBookPro16,4` 生成三码。在 `EFI/OC/config.plist` → `PlatformInfo` → `Generic` 填写自己的 `SystemSerialNumber`、`MLB`、`SystemUUID` 和 6 字节的 `ROM`。请勿公开这些信息。
4. 先用 U 盘测试启动，再将所选目录内的 `EFI` 文件夹复制到 EFI 分区根目录。双系统请保留 Windows 引导目录 `EFI/Microsoft`。

这四份配置均放宽了 SIP 和 AMFI 限制。使用 Recovery 安装脚本时请复制整个 `tools/` 目录。若有多个 macOS 卷组，请用 `--data` 或 `--system` 指定目标。

> **麦克风和摄像头没有授权弹窗？** 两份 Tahoe EFI 已内置 `NMTrust.kext`。安装 NVIDIA 驱动并重启后，按[麦克风与摄像头授权教程](docs/MIC-CAMERA.md)在 1401 中开启代码签名。请勿提前手动删除启动参数。

## 硬件支持

| 功能 | 实测情况 |
| --- | --- |
| 音频与输入 | 内置扬声器（ALC287 + 双 AW88399）、键盘和 GPIO 触控板可用。Tahoe 26.7.3 实测 NullMoth 3.4.1 与 NMXAudio 1.0.0 共存时双功放正常，无需删除。 |
| 网络与蓝牙 | BE200 Wi-Fi、蓝牙 A2DP 和 I226-V 有线网络可用。四份 EFI 均已换用 2027-01-01 Community Debug Wi-Fi 驱动（Sequoia `_20270101-b3ae4406c`、Tahoe `_20270101-100ccfd1b`）与 BlueToolFixup 2.9.0 Release，并默认启用 `-itlawdlcoex`（与 `-itlawdl` 同时）。 |
| [WPA3 与隔空投送实测](README-macOS26-Tahoe.md#airdrop-83ww) | 83WW + macOS 26 测试机换用 2027-01-01 驱动后，WPA3 连接问题已修复，已确认可连接 WPA2/WPA3 混合网络。iPhone → Mac 两次平均接收速度为 **15.83 MB/s** 和 **65.15 MB/s**。该构建现已随四份 EFI 发布；实测仅在 Tahoe 83WW 上完成。 |
| 83WW USB | [XHCI 14 口实测](docs/BIOS-VERSIONS.md#usb14)，两份 83WW 均用此映射且 `XhciPortLimit=false`（Tahoe 已实测；Sequoia 同配置待 15 实机验证）。Tahoe 26.7.3 实测：两个 USB-C 均协商到 10 Gbps，三个 USB-A 为 10/5/5 Gbps。升级时备份并配套更新 UTBMap 和配置。 |
| 雷电 4 / USB4 | 83WW 已验证，78WW 已集成驱动，尚未实测。 |
| 麦克风与摄像头 | **macOS 26 Tahoe（83WW）实测均可用**，需配合 [1401 App 开启代码签名](docs/MIC-CAMERA.md)。 |
| 尚未验证 | 长时间睡眠与唤醒、耳机口和 HDMI/DP 音频。 |

## 详细文档

在 macOS 下运行 `bash tools/check-runtime.sh` 可查看只读诊断摘要。发布前，在未填入个人三码的完整仓库中运行 `python3 tools/check-release.py`，检查四份配置和文件校验值。

- [安装与恢复](docs/INSTALL.md) · [BIOS 版本对照](docs/BIOS-VERSIONS.md) · [故障排查](docs/TROUBLESHOOTING.md)
- [EFI 配置详解](docs/EFI-DETAILS.md) · [双功放适配](docs/AUDIO-AW88399.md) · [旧版实测记录与致谢](docs/README-archive.zh-CN.md)
- [更新日志](docs/CHANGELOG.md) · [第三方组件](THIRD-PARTY.md) · [SHA-256 校验值](SHA256SUMS.txt)

## 致谢

- [Acidanthera](https://github.com/acidanthera) — OpenCore、Lilu、VirtualSMC、WhateverGreen、AppleALC 和 VoodooInput。
- [VoodooI2C](https://github.com/VoodooI2C/VoodooI2C) — I2C 触控板与设备支持。
- [Ersiter](https://github.com/Ersiter) — 提供 **83WW BIOS 适配方案**，包括 `APIC-CPU24` 替换、两条 PC02 补丁和 `TXHC` 五口 USB 映射。
- [Ersiter/Legion-ALC287-AW88399-macOS](https://github.com/Ersiter/Legion-ALC287-AW88399-macOS) — ALC287 共享 DAC 方案、AW88399Driver 和双 I2C 资源补丁。
- [Ersiter/AirportItlwm-BE200](https://github.com/Ersiter/AirportItlwm-BE200) — BE200 原生 Wi-Fi 支持，基于上游项目 [OpenIntelWireless/itlwm](https://github.com/OpenIntelWireless/itlwm)。
- [watchthelight-labs/WTLLegionCpuPower](https://github.com/watchthelight-labs/WTLLegionCpuPower) — 解决 Legion 30 W 功耗限制并修正 HWP 单位。适配过程中还参考了 [WTLLegionOpenCore](https://github.com/watchthelight-labs/WTLLegionOpenCore)、[WTLI2CArrowLake](https://github.com/watchthelight-labs/WTLI2CArrowLake)、[WTLIntelGfx](https://github.com/watchthelight-labs/WTLIntelGfx) 和 [WTLNvidiaGfx](https://github.com/watchthelight-labs/WTLNvidiaGfx)。
- [yuanshuai2017/LNLUSB4](https://github.com/yuanshuai2017/LNLUSB4) — 提供雷电 4 / USB4 软件连接管理器驱动，本项目将其移植到 Arrow Lake-HX。
- **NullMoth** — NVIDIA 驱动与工具链，驱动需单独安装。
- **Linux 音频参考** — [nadimkobeissi/16iax10h-linux-sound-saga](https://github.com/nadimkobeissi/16iax10h-linux-sound-saga) 和 [作者博客](https://www.wsjj.top/archives/176)。
