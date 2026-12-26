# Lenovo Legion Y9000P IAX10H · OpenCore EFI

[English](README.md) · **简体中文**

适用于 **83F5** 主板，硬件为 Intel Core Ultra 9 275HX、NVIDIA RTX 5070 Ti Laptop 和 Intel BE200。使用 OpenCore 1.0.8，实测系统为 macOS 15.8 和 26.7。

## 选择 EFI

请同时核对 **macOS 版本和 BIOS 版本**。不同 BIOS 使用的 ACPI 表和 USB 映射不同，混用可能导致无法启动。

| macOS | BIOS 78WW | BIOS 83WW |
| --- | --- | --- |
| 15 Sequoia | [Sequoia · 78WW](EFI-Sequoia-78WW/EFI) | [Sequoia · 83WW](EFI-Sequoia-83WW/EFI) |
| 26 Tahoe | [Tahoe · 78WW](EFI-Tahoe-78WW/EFI) | [Tahoe · 83WW](EFI-Tahoe-83WW/EFI) |

内置 Wi-Fi 驱动要求 Sequoia **15.4+** 或 Tahoe **26.4+**。

> **显卡驱动** · 图形加速和内屏亮度调节需要单独安装 NullMoth NVIDIA 驱动。未安装时，Tahoe 可能只有 1–3 FPS，首次设置时也可能黑屏。安装前请先阅读 [Tahoe 指南](README-macOS26-Tahoe.md)。

## 快速安装

1. 备份当前可用的 EFI，准备一个能启动的恢复 U 盘。
2. 使用 UEFI 启动，内屏选择独显直连。关闭 Secure Boot 和 VT-d，Resizable BAR 保持默认。
3. 用 [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) 为 `MacBookPro16,4` 生成三码。在 `EFI/OC/config.plist` → `PlatformInfo` → `Generic` 填写自己的 `SystemSerialNumber`、`MLB`、`SystemUUID` 和 6 字节的 `ROM`。请勿公开这些信息。
4. 先用 U 盘测试启动，再将所选目录内的 `EFI` 文件夹复制到 EFI 分区根目录。双系统请保留 Windows 引导目录 `EFI/Microsoft`。

这四份配置均放宽了 SIP 和 AMFI 限制。若安装了多个 macOS，运行 Recovery 脚本前请确认系统卷和数据卷属于同一套目标系统。

## 硬件支持

| 功能 | 实测情况 |
| --- | --- |
| 音频与输入 | 内置扬声器（ALC287 + 双 AW88399）、键盘和 GPIO 触控板可用。NullMoth 附带的 `NMXAudio.kext` 可能导致外放失效。 |
| 网络与蓝牙 | BE200 Wi-Fi、蓝牙 A2DP 和 I226-V 有线网络可用。隔空投送仍在测试，仅确认 iPhone → Mac 方向可传输。 |
| 雷电 4 / USB4 | 83WW 已验证，78WW 已集成驱动，尚未实测。 |
| 尚未验证 | 长时间睡眠与唤醒、摄像头、麦克风录音、耳机口和 HDMI/DP 音频。 |

## 详细文档

- [安装与恢复](docs/INSTALL.md) · [BIOS 版本对照](docs/BIOS-VERSIONS.md) · [故障排查](docs/TROUBLESHOOTING.md)
- [EFI 配置详解](docs/EFI-DETAILS.md) · [双功放适配](docs/AUDIO-AW88399.md) · [旧版实测记录与致谢](docs/README-archive.zh-CN.md)
- [更新日志](docs/CHANGELOG.md) · [第三方组件](THIRD-PARTY.md) · [SHA-256 校验值](SHA256SUMS.txt)
