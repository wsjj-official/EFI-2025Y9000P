# Lenovo Legion Y9000P IAX10H · OpenCore EFI

**English** · [简体中文](README.zh-CN.md)

OpenCore 1.0.8 for the **83F5** board with an Intel Core Ultra 9 275HX, NVIDIA RTX 5070 Ti Laptop GPU and Intel BE200. Tested on macOS 15.8 and 26.7.

## Choose your EFI

Match **both the macOS version and BIOS revision**. The ACPI tables and USB maps differ between BIOS revisions. Mixing builds can prevent booting.

| macOS | BIOS 78WW | BIOS 83WW |
| --- | --- | --- |
| 15 Sequoia | [Sequoia · 78WW](EFI-Sequoia-78WW/EFI) | [Sequoia · 83WW](EFI-Sequoia-83WW/EFI) |
| 26 Tahoe | [Tahoe · 78WW](EFI-Tahoe-78WW/EFI) | [Tahoe · 83WW](EFI-Tahoe-83WW/EFI) |

> **83WW** · Both folders use the [604-byte firmware APIC configuration](docs/BIOS-VERSIONS.md#apic604). Tahoe 26.7.3 has booted with these changes. Sequoia has passed static checks only. Before using either folder, check the original tables with `python3 tools/check-83ww-acpi.py /path/to/ACPIs`. Keep the matching OS drivers and back up your current EFI.

The bundled Wi-Fi driver requires **15.4+** on Sequoia or **26.4+** on Tahoe.

> **First install** · Use the default `config.plist` for your BIOS and macOS version. All four allow `IONDRVSupport` for the installer and Recovery. Once on the desktop, install the NVIDIA driver with 1401, keep its OpenCore changes and restart as prompted. Tahoe setup may still be slow or show a blank screen before acceleration is available. See the [Tahoe guide](README-macOS26-Tahoe.md#first-install).

## Quick start

1. Back up your working EFI and prepare a bootable USB drive for recovery.
2. Use UEFI and discrete graphics for the internal display. Disable Secure Boot and VT-d. Leave Resizable BAR at its default.
3. Use [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) for `MacBookPro16,4`. In `EFI/OC/config.plist` → `PlatformInfo` → `Generic`, set your own `SystemSerialNumber`, `MLB`, `SystemUUID` and six-byte `ROM`. Keep these values private.
4. Test the selected `EFI` folder on USB first. Copy it to the root of the EFI system partition, preserving `EFI/Microsoft` for Windows.

These builds relax SIP and AMFI restrictions. Copy the whole `tools/` folder for Recovery. With multiple installations, pass `--data` or `--system` to select an APFS volume group.

> **No microphone or camera prompt?** Both Tahoe profiles include `NMTrust.kext`. After installing the NVIDIA driver and restarting, use **This Mac → Switch code signing on** in 1401. Keep the installer boot arguments until then. Read the [permission and recovery guide](docs/MIC-CAMERA.md) before switching. This procedure does not apply to Sequoia.

## Hardware status

| Feature | Test results |
| --- | --- |
| Audio and input | Built-in speakers (ALC287 + dual AW88399), keyboard and GPIO trackpad work. Both amps worked with NullMoth 3.4.1 and NMXAudio 1.0.0 on Tahoe 26.7.3. Keep NMXAudio if playback works. |
| Networking | BE200 Wi-Fi, Bluetooth A2DP and I226-V Ethernet work. All four EFIs now bundle the 2027-01-01 Community Debug Wi-Fi driver (Sequoia `_20270101-b3ae4406c`, Tahoe `_20270101-100ccfd1b`) and BlueToolFixup 2.9.0 Release, with `-itlawdlcoex` enabled by default alongside `-itlawdl`. |
| [WPA3 and AirDrop tests](README-macOS26-Tahoe.md#airdrop-83ww) | The 2027-01-01 driver build fixed the WPA3 connection issue on the 83WW Tahoe test machine. It joined a WPA2/WPA3 mixed network and received two AirDrop transfers from an iPhone at **15.83 MB/s** and **65.15 MB/s**. This build is now bundled in all four EFIs; results were measured on Tahoe 83WW only. |
| USB on 83WW | [14-port XHCI map](docs/BIOS-VERSIONS.md#usb14), `XhciPortLimit=false` on both 83WW profiles (Tahoe measured; Sequoia shares the same map, not yet boot-tested). Measured on Tahoe 26.7.3: both USB-C ports negotiated 10 Gbps and the three USB-A ports negotiated 10/5/5 Gbps. Back up and update UTBMap and config.plist together. |
| Thunderbolt 4 / USB4 | Tested on 83WW. Driver included but unverified on 78WW. |
| Microphone and camera | Both tested and working on macOS 26 Tahoe (83WW). Requires [enabling code signing in the 1401 app](docs/MIC-CAMERA.md). |
| Unverified | Long sleep and wake, headphone jack and HDMI/DP audio. |

## Documentation

Run `bash tools/check-runtime.sh` on macOS for a read-only hardware snapshot. Before publishing, run `python3 tools/check-release.py` on a clean checkout to verify all four profiles and file hashes.

Detailed guides are in Simplified Chinese.

- [Installation and recovery](docs/INSTALL.md) · [BIOS revisions](docs/BIOS-VERSIONS.md) · [Troubleshooting](docs/TROUBLESHOOTING.md)
- [EFI configuration](docs/EFI-DETAILS.md) · [Speaker setup](docs/AUDIO-AW88399.md) · [Original test notes and credits](docs/README-archive.zh-CN.md)
- [Changelog](docs/CHANGELOG.md) · [Third-party components](THIRD-PARTY.md) · [SHA-256 checksums](SHA256SUMS.txt)

## Acknowledgements

- [Acidanthera](https://github.com/acidanthera) — OpenCore, Lilu, VirtualSMC, WhateverGreen, AppleALC and VoodooInput.
- [VoodooI2C](https://github.com/VoodooI2C/VoodooI2C) — I2C trackpad and device support.
- [Ersiter](https://github.com/Ersiter) — The **83WW BIOS fixes**, including the `APIC-CPU24` replacement, both PC02 patches and the five-port `TXHC` map.
- [Ersiter/Legion-ALC287-AW88399-macOS](https://github.com/Ersiter/Legion-ALC287-AW88399-macOS) — Shared DAC support for ALC287, AW88399Driver and the dual I2C resource patch.
- [Ersiter/AirportItlwm-BE200](https://github.com/Ersiter/AirportItlwm-BE200) — Native BE200 Wi-Fi support, based on [OpenIntelWireless/itlwm](https://github.com/OpenIntelWireless/itlwm).
- [watchthelight-labs/WTLLegionCpuPower](https://github.com/watchthelight-labs/WTLLegionCpuPower) — Fixes for the Legion 30 W power limit and HWP units. We also drew on [WTLLegionOpenCore](https://github.com/watchthelight-labs/WTLLegionOpenCore), [WTLI2CArrowLake](https://github.com/watchthelight-labs/WTLI2CArrowLake), [WTLIntelGfx](https://github.com/watchthelight-labs/WTLIntelGfx) and [WTLNvidiaGfx](https://github.com/watchthelight-labs/WTLNvidiaGfx).
- [yuanshuai2017/LNLUSB4](https://github.com/yuanshuai2017/LNLUSB4) — Thunderbolt 4 and USB4 software connection manager, ported here to Arrow Lake-HX.
- **NullMoth** — NVIDIA driver and tools. The driver is distributed separately.
- **Linux audio references** — [nadimkobeissi/16iax10h-linux-sound-saga](https://github.com/nadimkobeissi/16iax10h-linux-sound-saga) and [the project author's blog post](https://www.wsjj.top/archives/176).
