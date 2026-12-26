# Lenovo Legion Y9000P IAX10H · OpenCore EFI

**English** · [简体中文](README.zh-CN.md)

OpenCore 1.0.8 for the **83F5** board with an Intel Core Ultra 9 275HX, NVIDIA RTX 5070 Ti Laptop GPU and Intel BE200. Tested on macOS 15.8 and 26.7.

## Choose your EFI

Match **both the macOS version and BIOS revision**. The ACPI tables and USB maps differ between BIOS revisions. Mixing builds can prevent booting.

| macOS | BIOS 78WW | BIOS 83WW |
| --- | --- | --- |
| 15 Sequoia | [Sequoia · 78WW](EFI-Sequoia-78WW/EFI) | [Sequoia · 83WW](EFI-Sequoia-83WW/EFI) |
| 26 Tahoe | [Tahoe · 78WW](EFI-Tahoe-78WW/EFI) | [Tahoe · 83WW](EFI-Tahoe-83WW/EFI) |

The bundled Wi-Fi driver requires **15.4+** on Sequoia or **26.4+** on Tahoe.

> **Graphics** · Install the NullMoth NVIDIA driver separately for acceleration and brightness control. Without it, Tahoe may run at 1–3 FPS or show a blank setup screen. Read the [Tahoe guide](README-macOS26-Tahoe.md) before installing.

## Quick start

1. Back up your working EFI and prepare a bootable USB drive for recovery.
2. Use UEFI and discrete graphics for the internal display. Disable Secure Boot and VT-d. Leave Resizable BAR at its default.
3. Use [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) for `MacBookPro16,4`. In `EFI/OC/config.plist` → `PlatformInfo` → `Generic`, set your own `SystemSerialNumber`, `MLB`, `SystemUUID` and six-byte `ROM`. Keep these values private.
4. Test the selected `EFI` folder on USB first. Copy it to the root of the EFI system partition, preserving `EFI/Microsoft` for Windows.

These builds relax SIP and AMFI restrictions. On Macs with multiple macOS installations, verify the target System and Data volumes before running Recovery scripts.

## Hardware status

| Feature | Test results |
| --- | --- |
| Audio and input | Built-in speakers (ALC287 + dual AW88399), keyboard and GPIO trackpad work. NullMoth’s `NMXAudio.kext` can interfere with speaker output. |
| Networking | BE200 Wi-Fi, Bluetooth A2DP and I226-V Ethernet work. AirDrop is experimental, with transfers confirmed only from iPhone to Mac. |
| Thunderbolt 4 / USB4 | Tested on 83WW. Driver included but unverified on 78WW. |
| Unverified | Long sleep and wake, webcam, microphone recording, headphone jack and HDMI/DP audio. |

## Documentation

Detailed guides are in Simplified Chinese.

- [Installation and recovery](docs/INSTALL.md) · [BIOS revisions](docs/BIOS-VERSIONS.md) · [Troubleshooting](docs/TROUBLESHOOTING.md)
- [EFI configuration](docs/EFI-DETAILS.md) · [Speaker setup](docs/AUDIO-AW88399.md) · [Original test notes and credits](docs/README-archive.zh-CN.md)
- [Changelog](docs/CHANGELOG.md) · [Third-party components](THIRD-PARTY.md) · [SHA-256 checksums](SHA256SUMS.txt)
