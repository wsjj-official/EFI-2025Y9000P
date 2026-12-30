# macOS 26（Tahoe）可开机 EFI — 说明与改动清单

适用机器：Lenovo Legion Y9000P IAX10H / 83F5 / Core Ultra 9 275HX / RTX 5070 Ti Laptop
对应仓库目录：**`EFI-Tahoe-78WW/EFI/`**（macOS 26 用）；对照的是同仓库的 `EFI-Sequoia-78WW/`（macOS 15，长期验证）

> **⚠️ 2026-12-30 更新**：**26 两份（`EFI-Tahoe-78WW/`、`EFI-Tahoe-83WW/`）均已换用 2026-12-30 新 AWDL Debug Wi-Fi（AirportItlwm 2.4.0，构建 `_20261230-36fda8572`，27,726,280 B）+ BlueToolFixup 2.9.0 Debug（150,144 B），boot-args 默认启用 `-itlawdl -itlawdlcoex`**；Sequoia 两份（`EFI-Sequoia-78WW/`、`EFI-Sequoia-83WW/`）同步换入各自系统的同批新驱动并同样默认启用 `-itlawdl -itlawdlcoex`。四份都使用 `-btlfxa2dpcheck`，Tahoe 两份另用 `TSC_sync_margin=0`、`-ibtcompatbeta`；无 `itlwm_he=1`、无 `-v`。驱动相关以本条和各 profile 的 `config.plist` 为准。
>
> **83WW** 请使用 [Tahoe 83WW](EFI-Tahoe-83WW/EFI)，并核对[原厂 ACPI](docs/BIOS-VERSIONS.md#apic604)。78WW 和 83WW 的 ACPI 不可混用。
参考包：外部拿到的 `Tahoe-EFI-share`（别人做的 macOS 26 适配起点，作者自己标注 "not ready to boot"）

---

## 0. 一句话结论

**主用包 = 你那份能开机的 macOS 15 EFI 的硬件配置（ACPI / Booter / DeviceProperties / USB / SMBIOS 全部不动）
＋ 只把 macOS 26 真正需要的驱动和参数换进来。**

`Tahoe-EFI-share` 那份不是"稍微改一下就能用"，它把你这台机器上**已经验证过能开机**的 6 处关键配置改掉了
（ACPI 表、DMAR 丢弃、Booter 两个内存修复、ScanPolicy、APFS Jumpstart、CSR），这些恰好属于"能过 OpenCore
但卡在内核交接"那一类。所以我没有以它为底包，而是只从它里面取 macOS 26 专属的驱动。

---

<a id="first-install"></a>
## 1. 首次安装与恢复

1. 备份能启动的 EFI。根据 BIOS 选择 [Tahoe 78WW](EFI-Tahoe-78WW/EFI) 或 [Tahoe 83WW](EFI-Tahoe-83WW/EFI)，使用其中的默认 `config.plist`。
2. 保持 `Kernel > Block` 中 `com.apple.iokit.IONDRVSupport` 的 `Enabled=false`。这个开关控制屏蔽规则。关闭屏蔽后，安装器和 Recovery 可以使用固件提供的画面。两份 Sequoia 默认配置没有此屏蔽项，效果相同。
3. 进入桌面后，通过 [1401](https://github.com/nullmoth/1401) 安装与当前 macOS 匹配的 NVIDIA 驱动。保持启动盘连接，核对它准备修改的 OpenCore 配置。独显直连时安装程序可能重新开启屏蔽，以便 NVRMFB 接管显示。保留这些修改，按提示重启。
4. 如果从 U 盘启动，确认显卡加速正常后再备份并迁移已调好的 EFI，保留 Windows 引导文件。已安装驱动的用户更新仓库时也应保留 1401 的设置。

> **麦克风与摄像头** · macOS 26 Tahoe（83WW）实测均可用。两份 Tahoe EFI 均已内置 NMTrust。安装 NVIDIA 驱动并正常重启后，需按[授权教程](docs/MIC-CAMERA.md)在 1401 App 中开启代码签名。

允许基础显示无法保证所有机器都能完成首次设置。若只看到鼠标指针，可参考第 6 节的故障处理。参见 [NullMoth 显示配置说明](https://github.com/nullmoth/nvidia-macos-driver#wiring-into-an-existing-opencore-setup)。

> 判断依据（在 macOS 15 上执行，26 卷假设挂在 `/Volumes/Tahoe`）：
> ```sh
> ls /Volumes/Tahoe/Library/Extensions | grep -i nv      # 有 NVRM.kext 等 4 个就说明装了
> ls /Volumes/Tahoe/Library/GPUBundles                   # 应有 NVMTLDriver.bundle
> ```

---

## 2. 26 参考包里被改掉、我改回来的东西（逐条）

| # | 项目 | 你的 15 EFI（能开机） | `Tahoe-EFI-share` | 本包采用 | 为什么 |
| --- | --- | --- | --- | --- | --- |
| 1 | ACPI 表 | 整机补丁 `DSDT.aml`（671 KB）+ 9 个 SSDT（含 HPET、PS2K-HID） | **删掉 DSDT**，换成另一套 SSDT（SBUS/MCHC 拆开、加 `APIC-CPU24`、`SSDT-USB-Reset`），HPET / PS2K 那两条没了 | **15 的** | 这套表是你机器上验证过的；26 那套是"统计 CPU 数量"的实验组合，没在你机器上验证过 |
| 2 | ACPI > Delete | 丢弃 `DMAR` | **改成"替换 856 字节 APIC"**，DMAR 这条没了 | **15 的** | 项目 README 写得很清楚：Core Ultra 上留着 DMAR 会在内核交接处卡住 |
| 3 | ACPI > Patch | HPET/IPIC/RTC/TIMR/PS2K 五条 + 2 条 DSDT 补丁 | 只剩 2 条 + 一条按字节偏移改 `PC02` 的补丁 | **15 的** | 同上，属于已验证组合 |
| 4 | Booter Quirks | `DevirtualiseMmio=1`、`SetupVirtualMap=1`、MMIO 白名单 `0xFF000000` | **两个都改成 0**，白名单**清空** | **15 的** | 这两项关掉是最典型的"能过 OpenCore、卡在内核"的原因 |
| 5 | `Misc > Security > ScanPolicy` | `0`（扫所有盘） | **`2817`** | **0** | 2817 = `0x0B01`，只有 FS 位（APFS/HFS/NTFS），**没有设备位**（NVMe `0x80000`、SATA `0x10000`）→ 可能根本扫不到系统盘 |
| 6 | `UEFI > APFS > EnableJumpstart` | `true` | **`false`** ＋ 塞了个 `apfs_aligned.efi`（其实就是 Apple 的 `apfs.efi`，2025-04-18 构建） | **`true`，不要那个驱动** | 你 15 用 OpenCore 内置 jumpstart 就能读这块 NVMe；两套 APFS 驱动同时在场只会多一个变量 |
| 7 | `csr-active-config` | `0x0A43` | **`0xFF0F0000`** | **`0x0A43`** | NullMoth 驱动文档写的就是 `0x0A43`（"the tested value"）。`0xFF0F0000` 是 OCLP 时代"全关 SIP"的老写法 |
| 8 | `Kernel > Block` | 仅排除 `AppleEthernetRL` | 外部参考包排除 `IONDRVSupport` | 保留有线网卡规则 | 首次安装允许基础显示，安装显卡驱动时由 1401 调整。 |
| 9 | `boot-args` | 含 `alcid=13 alcverbs=1 nvrmacpibl=1 itlwm_he=1` | **少了 `alcid` / `alcverbs` / `itlwm_he`**，多了 `-amfipassbeta debug=0x100` | **合并**（见第 4 节） | `-ibtcompatbeta` 是 Dortania 明确写的"macOS 26 上用 Intel 蓝牙必须加"；`gfxrst=4` 是"装了 WhateverGreen + NVIDIA 时必须加，否则 panic" |
| 10 | CPUFriend + DataProvider | 没有 | 有（按 `MacBookPro16,4` 采的 275HX 电压表） | **不加** | 属于能效调优，和开机无关；当前 EFI 已统一使用 16,4 |
| 11 | SMBIOS | `MacBookPro16,2` | `MacBookPro16,4` | **`MacBookPro16,4`** | 当前四份 EFI 已统一机型，生成三码时请使用 16,4 |
| 12 | 三码 | 空 | `REPLACE_WITH_YOUR_OWN_VALUE`（长度都不对） | **空（同 15）** | 非法字符串比空更糟。iServices 要用请自己跑 GenSMBIOS |
| 13 | 启动菜单 | `PickerMode=External` + OpenCanopy + ResetNvramEntry | `Builtin`，**HideAuxiliary=true**，没有 OpenCanopy / ResetNvramEntry | **15 的** | 26 那份看不到 Recovery、"Reset NVRAM" 入口，出问题时连自救手段都没有 |
| 14 | `Misc > Debug > Target` | `3` | `0`（全关） | **`67`** | 加上文件日志。黑屏时唯一证据就是 EFI 分区里的 `OC\Logs\opencore-*.txt` |

---

## 3. 从 26 参考包换进来的驱动（都只在 Darwin 25 生效）

`MinKernel` 我保留了原作者的值，等于"只给 macOS 26 用"，你在 15 上继续用旧 EFI 就行。

| kext | 版本 | MinKernel | 作用 |
| --- | --- | --- | --- |
| `NMHDA.kext` | 1.0.0 | 25.0.0–25.99.99 | Tahoe 的 HDA 控制器适配（macOS 26 把 AppleHDA 从系统里拿掉了） |
| `SimpleHDA.kext` | 1.0.0 | 25.0.0–25.99.99 | 在 Tahoe 上把 AppleHDA 找回来，配合 AppleALC 才能出声音 |
| `AirportItlwm.kext` | **四份均为 `_20261230-36fda8572`（AWDL Debug）**：Tahoe 两份 27,726,280 B，`6116356d…`；Sequoia 两份 27,657,480 B，`82be5921…` | 25.4.0–25.99.99（Tahoe）/ 24.4.0–24.99.99（Sequoia） | BE200 的 Tahoe 版（IO80211 / Skywalk ABI 和 15 不一样，不能混用）；带 AWDL：隔空投送仅 iPhone → Mac。**四份均默认 `-itlawdlcoex`** |
| `IntelBluetoothFirmware-2.5.1.kext` | 2.5.1 | 全部 | Intel 蓝牙固件（26 用） |
| `IntelBTPatcher-BE200-25x.kext` | 2.5.0 | 全部 | BE200 专用 patcher；**2026-12-06 起禁用**（与新 BlueToolFixup 的 bluetoothd 补丁冲突） |
| `BlueToolFixup.kext` | **四份均为 Eric 2.9.0 Debug**（`e533f38b…`，150,144 B，构建 `36fda8572`） | 21.0.0+（Tahoe）/ 19.0.0+（Sequoia，config 值） | 默认开启本地钥匙串读取 / 硬件 IRK 列表 / FastConnect A2DP / **AirPods 空间音频**；仍认 `-btlfxa2dpcheck`；需先加载 Lilu、保留 Intel 蓝牙固件 |
| `AW88399Driver.kext` | 0.2 | 25.0.0–25.99.99 | 两颗 AW88399 功放（0x34 / 0x35） |
| `LNLUSB4.kext` | 0.7.2（Arrow Lake 移植） | 25.0.0–25.99.99 | 雷电 4 / USB4 SW CM（NHI `8086:7ec2`）；四份 EFI 已内置（83WW 实测，78WW 未测） |
| 触控板（VoodooI2C 2.9.1 修复版） | `VoodooI2C` **`319796d7…`**（149,176 B，dual-resource 补丁重编）/ `VoodooI2CHID` `af6d3352…` / `VoodooGPIO` `05f058ee…` | 全部 | **GPIO 中断模式**（`-vgpio-mtp-allow-irq`）+ `SSDT-TPDG.aml`；2026-12-19 实测通过：触控板中断 + 双功放立体声，见主 README §3.8 |

**被替换掉的 15 专用驱动**：`AirportItlwm-Sequoia-BE200`、`IntelBluetoothFirmware 2.5.0`、`IntelBTPatcher 2.5.0`
（这三个已从包内删除，不是留着不用，避免误加载）。

> 2026-12-06 又换了两处：`AirportItlwm-Tahoe-BE200` → `AirportItlwm.kext`（`eb65366d`，带 AWDL）；
> `BlueToolFixup` FixA2DP → **Eric `1e578f0`**（多了 IRK / 本地钥匙串 / 空间音频）；`IntelBTPatcher` 随之禁用。
>
> 2026-12-19 再把测试版同步进来：Wi-Fi → **`44ff4705`**（20261216 构建）、蓝牙 → **Eric 2.8.1**；触控板 → 修复版 `VoodooI2C` **`319796d7…`**（dual-resource 补丁重编）+ `VoodooI2CHID` `af6d3352…` + 新插件 + `SSDT-TPDG.aml`，boot-args `-vgpio-mtp-allow-irq`，**实测通过（触控板中断 + 立体声双功放）**，见主 README §3.8。
>
> 2026-12-30：**26 两份（`EFI-Tahoe-78WW/`、`EFI-Tahoe-83WW/`）均换用 AWDL Debug Wi-Fi（`_20261230-36fda8572`，27,726,280 B，`6116356d…`）与 BlueToolFixup 2.9.0 Debug（`e533f38b…`，150,144 B）**，boot-args 增加 `-itlawdlcoex`；Sequoia 两份同样换用各自系统的新构建与 2.9.0 Debug 并加 `-itlawdlcoex`。

> 2026-12-22 装 NullMoth **1401** 后（**26 两份**：`EFI-Tahoe-83WW/` 与 `EFI-Tahoe-78WW/` 均已同步；83WW 的仓库版与测试 `EFI-83WW-test\EFI-Tahoe-83WW\` 一致）：新增 `Kexts/NMTrust.kext`（`com.nullmoth.NMTrust 1.0.0`，x86_64，Darwin 25.0.0–25.99.99，`Kernel > Add` 中位于 `Lilu.kext` 之后）——让 WindowServer 在保持代码签名的情况下加载 NullMoth 临时签名驱动；`Tools/NullMothSafe.efi` 由 27,648 B（`f99c1fa3…`）更新为 **29,184 B（`54f03812…`）**；boot-args 追加 **`nvrmtgp=1 nvrmgps=1 nvrmnvpcf=1`**。78WW 与 83WW 内容相同（不含各自板级 ACPI/USB 差异）。

其余 28 个 kext 全部原样沿用你 15 的包（Lilu 1.7.3、VirtualSMC 1.3.9、AppleALC 1.9.8、WhateverGreen 1.7.2、
VoodooI2C 2.9.1、USBToolBox + 你的 UTBMap、YogaSMC、NVMeFix…）。

---

## 4. 初装默认 `boot-args`

```text
keepsyms=1 -ibtcompatbeta gfxrst=4
nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsnosmooth
amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0
alcid=13 alcverbs=1 nvrmacpibl=1 -btlfxa2dpcheck -itlawdl -itlawdlcoex TSC_sync_margin=0
nvrmtgp=1 nvrmgps=1 nvrmnvpcf=1        # 2026-12-22 NullMoth 1401 起：26 两份（78WW + 83WW）都有
```

| 参数 | 来源 | 为什么必须在 |
| --- | --- | --- |
| `nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsnosmooth` | 15 | NullMoth 驱动的启动前提（少一个驱动就不接管屏幕） |
| `amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0` | 15 | 初装兼容参数。使用 [1401 开启代码签名](docs/MIC-CAMERA.md)后由应用移除，不要手动加回。 |
| `gfxrst=4` | 26 | **装了 WhateverGreen 就必须加**，否则 WEG 的开机画面拷贝会读到已释放内存 → panic |
| `-ibtcompatbeta` | 26 | macOS 26 上用 Intel 蓝牙必须加（Dortania 明确写的） |
| `-btlfxa2dpcheck` | 26（2026-10-31 起） | 启用 `BlueToolFixup` FixA2DP 的 A2DP 快连门控（解决 AirPods 连上没声）；取代原来的 `-btlfxbe200key`（BE200 实验版） |
| `alcid=13 alcverbs=1` | 15 | ALC287 layout 13 + 共享 DAC 的 verb hook |
| `-itlawdl` | 26（2026-12-06 起） | 打开 AWDL：**隔空投送（仅 iPhone → Mac）**、随航、手机镜像；作用及限制见[接收实测](#airdrop-83ww) |
| `-itlawdlcoex` | **四份（2026-12-30 起默认启用）** | 开启后实际传输优先：确认 AirDrop 传输后优先处理投送流量，普通 Wi-Fi 等待、后台扫描暂停，长时间传输可能导致 Wi-Fi 断开；四份都在 `-itlawdl` 基础上同时启用 |
| `TSC_sync_margin=0` | 26（2026-12-06 起） | 配 `CpuTscSync`（BIOS 关 VT-d），避免 TSC 漂移导致卡启动 |
| `-vgpio-mtp-allow-irq` | 26（2026-12-19 修复版起） | 允许 VoodooGPIO MeteorPoint 走 GPIO 中断；四份 EFI 都在用（主 README §3.8） |
| `nvrmtgp=1 nvrmgps=1 nvrmnvpcf=1` | 26 两份（2026-12-22 NullMoth 1401 起） | GPU TGP / GSP / NVPCF 实验开关，由 1401 安装时追加；配 `NMTrust.kext`（Darwin 25）。78WW + 83WW 都有 |
| `nvrmacpibl=1` | 15 | 让 NVKMS 自己注册内屏背光（亮度滑块 / 亮度键） |
| `-v` | 15 | 详细日志；**正式包默认不带**，排错时临时加 |

**没有** `nv_disable=1`、`-wegnoegpu`、`agdpmod=pikera` —— 这三个都会把 NVIDIA 卡藏起来，是驱动文档里明确禁止的。

---

## 5. 关于"进不了桌面"：这才是关键，EFI 只能解决一半

先把结论摊开说，免得你反复白试：

**你这台机器的内屏接在独显上，核显（Arrow Lake `8086:7D67`）macOS 根本没有驱动，而且配置里已经用
`disable-gpu` 关掉了。**

**实测结论（2026-10-31 更正）：没有 NVIDIA 驱动时，macOS 26 仍然能进桌面，但只有约 1–3 FPS**
—— 鼠标要拖很久才动、窗口几乎画不出来，因为这时是固件/旧帧缓冲在推像素，没有 GPU 加速。
所以"能进系统但卡成幻灯片"不是 EFI 配错了，而是**还没装显卡驱动**；装上 NullMoth 驱动后恢复正常帧率。
（更早的版本里我写过"没有驱动就一定是黑屏 + 鼠标"，那是按别人机器的情况推断的，本机实测不成立。）

NullMoth 驱动自己的文档给了几条硬事实（[README](https://github.com/nullmoth/nvidia-macos-driver)）：

- 支持范围：`macOS 15.5 Sequoia 或更新，或 26 Tahoe, x86_64` —— **Tahoe 是支持的**，所以 26 有戏；
- 初装默认使用上面的 `boot-args` 组合 + `csr-active-config` 含 `0x0A43` + `SecureBootModel = Disabled` + `Lilu` 和 `AMFIPass` 在 `Kernel > Add` 里启用；
- 已装驱动并使用独显直连时，由 1401 判断是否需要排除 `IONDRVSupport` 以便 NVRMFB 接管。
- **NVAccel 分 15 / 26 两套构建**（`NM_TAHOE=1`）。文档原话：*"an accelerator built against an older ABI loads,
  but NVRMFB refuses all its VRAM requests and the desktop stays black."*
  → 也就是说：**在 26 上如果用的是给 15 编的那套，驱动能加载，但桌面就是黑的。**
- 安装器 / Recovery 跑在固件 framebuffer 上，那时候**不能**排除 `IONDRVSupport`。

若安装后黑屏，先检查是否已安装 Tahoe 对应的 NVAccel，再检查 1401 修改的是哪份启动配置。不要在已装驱动的系统上直接覆盖默认配置。

---

## 6. 测试步骤

### 步骤 1：备份

把现在能开机的 EFI 整个拷到 U 盘或另一块盘。两个新包都没有动你原来的 `Legion-Y9000P-IAX10H-EFI` 和 `Tahoe-EFI-share`。

### 步骤 2：确认 / 安装 26 卷上的 NVIDIA 驱动

先按第 1 节那两条命令确认 `/Volumes/<26卷>/Library/Extensions` 里有没有 `NVRM.kext`。

- 已安装驱动时，保留 1401 调整过的配置，直接验证显示输出。
- 尚未安装时，先用默认配置进入桌面，再运行 1401。不要跨系统复制 NVAccel。

### 步骤 2.5：还没装驱动、设置界面又画不出来时——用 `finish-setup.sh` 先造账号

**症状**：全新装好的 26，第一屏设置界面（语言选择 / Setup Assistant）黑屏，只有光标；驱动要进系统才装得上。

**2026-11-17 实测可用的绕法**（BIOS 83WW + 26.x）：

1. 开机进 **Recovery** → 实用工具 → 终端；
2. 执行（U 盘里 1401 那份或本仓库这份都行）：

   ```sh
   sh "/Volumes/1401/NullMoth/finish-setup.sh"
   # 或
   sh "/Volumes/<U盘>/finish-setup.sh"
   ```

3. 按提示输入账号名 / 全名 / 密码；脚本会建管理员账号（UID 501）、写自动登录、并打上 `.AppleSetupDone`；
4. `reboot` → 正常启动会走完剩余配置界面 → 进桌面。**这时仍然只有 1–3 FPS**（固件帧缓冲在推像素）；
5. 在桌面用 1401 Mac app 装 NullMoth → 重启后恢复正常帧率，再把自动登录关掉：

   ```sh
   sudo rm -f /private/etc/kcpassword
   ```

   并在「系统设置 → 用户与群组 → 自动登录」里选「关闭」。

> 不想自动登录就加 `--no-autologin`；登录窗口也是同一个缺失驱动在画，必要时点屏幕中间盲输密码回车。
> 脚本对已有账号 / 已有 `.AppleSetupDone` 的系统直接退出，不会改动任何东西。


### 步骤 3：检查首次启动

若安装器无法显示，请核对实际启动的 EFI 与第 1 节的屏蔽规则。若已进入首次设置但只有光标，请检查驱动安装情况，参考步骤 2.5。

### 步骤 4：验证显卡驱动

按 1401 提示重启。检查“系统信息 → 图形卡/显示器”中的 NVIDIA 型号、Metal 支持及主显示器。保留已生效的配置。

### 步骤 5：黑屏了怎么取证

需要日志时先按第 12 节临时开启文件日志。重启回 Windows，把 EFI 分区里的
`EFI\OC\Logs\opencore-*.txt` 拷出来，重点看最后 30 行和这几个关键字：

```text
OC: Prelinked status          -> Success 表示 kext 全部注入成功
EXITBS                        -> 内核交接完成
nvrm / NVRMFB / NVAccel       -> 有没有加载
Waiting for / Service exited  -> 卡在哪个服务
```

拿到日志，就能区分是"内核没起来"（EFI 的事）还是"内核起来了、WindowServer 没画面"（驱动的事）。

---

## 7. 已知取舍 / 限制

| 项目 | 说明 |
| --- | --- |
| **VT-d / 有线网** | 我保留了"丢弃 `DMAR`"（Core Ultra 留着会在内核交接处卡）。代价：社区反馈 macOS 26 的以太网更依赖 VT-d，所以 **I226 有线网在 26 上可能不认**。Wi-Fi 走 BE200，不受影响。如果确认能开机后要修有线网，那是"改 DMAR 表 + 开 BIOS VT-d"的活，得另做，且有可能把开机卡回去。 |
| **Wi-Fi 的 `MinKernel`** | 四份均使用 `AirportItlwm.kext` `_20261230-36fda8572`（AWDL Debug）：Tahoe 两份为 27,726,280 B、`25.4.0–25.99.99`；Sequoia 两份为 27,657,480 B、`24.4.0–24.99.99`。更早系统需另行验证兼容构建。 |
| **隔空投送 / 空间音频** | 隔空投送是尝鲜功能：**仅 iPhone → Mac**（见 [83WW 接收实测](#airdrop-83ww)）；`Mac → iPhone` 未验证。AirPods 空间音频/头部追踪由 Eric 版 `BlueToolFixup` 默认开启。 |
| **三码** | 沿用了 15 包的空值。开机不受影响，iCloud / iMessage / App Store 要用请自己用 GenSMBIOS 生成 `MacBookPro16,4` 的三码填进 `PlatformInfo > Generic`。 |
| **SMBIOS 备选** | 如果进系统后独显画面异常（例如 AGDP 策略问题），可以试 `MacPro7,1`（纯独显机型，也在 Tahoe 支持列表里）。这个改动会连带影响 CPU 电源管理表现，属于第二选择。 |
| **WhateverGreen** | 社区反馈 WEG 在 26 上对 AMD 有兼容问题；你这台没有 AMD，也没有被支持的核显，WEG 基本是空转。但 NullMoth 文档要求"装了 WEG 就加 `gfxrst=4`"，所以我留着 WEG 并加了 `gfxrst=4`。如果日志里出现 WEG 相关的 panic，可以整条移除 WEG。 |
| **`-v` 详细日志** | 正式包默认**不带** `-v`；排错时临时加回，稳定后再去掉，并把 `Misc > Debug` 关掉。 |

---

<a id="airdrop-83ww"></a>

### 隔空投送接收实测（2026-12-30）

测试机为 Y9000P，BIOS 83WW，macOS Tahoe 26.7.3（25G342），Intel BE200，AirportItlwm 2.4.0（AWDL Debug 构建 `_20261230-36fda8572`；BlueToolFixup 2.9.0 Debug）。五次 iPhone → Mac 接收均成功。表中信道指 Mac 关联的 Wi-Fi 网络。AirDrop 通过 `awdl0` 传输，使用的信道可能不同。

| 完成时间 | Mac 的 Wi-Fi 状态 | AWDL 启动参数 | 文件大小 | 平均接收速度 | 估算传输时间 |
| --- | --- | --- | ---: | ---: | ---: |
| 20:00:03 | OPPO 热点，2.4 GHz 信道 1 | `-itlawdl` | 17.33 MB | 1.80 MB/s | 9.65 秒 |
| 20:08:07 | OPPO 热点，5 GHz 信道 157 | `-itlawdl` | 17.33 MB | 2.18 MB/s | 7.96 秒 |
| 20:19:57 | OPPO 热点，5 GHz 信道 157 | `-itlawdl -itlawdlcoex` | 49.65 MB | 6.29 MB/s | 7.90 秒 |
| 20:25:26 | 自动连接 5 GHz 网络，信道 36 | `-itlawdl -itlawdlcoex` | 50M 档 | 9.15 MB/s | — |
| 20:26:47 | Wi-Fi 开启，未连接任何无线网络 | `-itlawdl -itlawdlcoex` | 49.65 MB | **18.52 MB/s** | 2.68 秒 |

**未连接无线网络时测得本轮最高接收速度 18.52 MB/s（148.14 Mbps）。** 20:25 的测试中，Mac 已自动连上信道 36。20:26 重新开启 Wi-Fi 后，直到接收完成都没有新的关联成功记录。复测时可先确认 Mac 是否自动加入了附近的已知网络。

速度取自 `sharingd` 的 `AirDrop.TransferResult.bytesPerSec`，按十进制 MB 换算。传输时间按文件大小和速度估算。20:25 的记录仅能确认系统大小分档为 `50M`，因此未估算用时。

重启后确认 `AWDLCoexMode=1`。20:19 测试后读取的虚拟 BSS_STA（`type=5`）激活记录显示 AWDL 信道 149、热点信道 157。末次测试后读取的最近一次激活记录为 `type=5`、`channel=149`、`homechannel=149`，无法据此还原传输全程的信道变化。

普通 Wi-Fi 与 AWDL 共享无线资源，调度差异可能影响吞吐量。每组只有一次记录，部分文件大小和接入点也不同，无法单独确定断开热点或开启参数的提速幅度。建议固定文件、距离和设备，每次只改变一个条件，多次接收后比较中位数。

**2026-12-30 起，四份 EFI 均默认启用 `-itlawdlcoex`（与 `-itlawdl` 同时）。** 上述测试在 Tahoe-83WW 上配合 `-itlawdl` 进行；另外三份（Tahoe-78WW、Sequoia-78WW、Sequoia-83WW）同步了同批驱动与参数，尚未逐台实机验证。根据[驱动作者说明](https://github.com/Ersiter/AirportItlwm-BE200#readme)，确认 AirDrop 传输后会优先处理投送流量，普通 Wi-Fi 流量需等待，后台扫描会暂停。长时间传输可能导致 Wi-Fi 断开。

## 8. 回退

1. 把备份的原 EFI 覆盖回去即可 —— 本包没有改动机器上任何原有文件。
2. 本包会覆盖 NVRAM 里的 `boot-args` 和 `csr-active-config`（`NVRAM > Delete` 里已列入，每次启动重写）。
   想恢复原值，用旧 EFI 启动一次就行。
3. 如果进了系统但显示不对，OpenCore 菜单里还有 `1401: Start once without NVIDIA driver`（本次不加载驱动）
   和 `1401: Remove NVIDIA driver`（永久移除）两个入口，这两个是 15 包里原有的，我保留了。

---

## 9. 这个包里到底改了什么文件

```
EFI/OC/config.plist                     ← 主要改动都在这（对比基线见第 2 节表格）
EFI/OC/Kexts/                            ← 删 3 个、换入 6 个（见第 3 节），其余 28 个原样
EFI/OC/ACPI/                             ← 完全沿用 15 包（10 张表，一张没动）
EFI/OC/Drivers/                          ← 完全沿用 15 包（HfsPlus / OpenRuntime / ResetNvramEntry / OpenCanopy）
EFI/OC/Tools/NullMothSafe.efi            ← 2026-12-22 起 78WW 与 83WW 都是 1401 新版（29,184 B，54f03812…）
EFI/OC/Resources/                        ← 沿用（OpenCanopy 图标）
EFI/BOOT/BOOTx64.efi                     ← 沿用
```

`config.plist` 里实际动到的字段，只有这些：

- `Kernel > Add`（重建顺序 + 换驱动）
- `Kernel > Block` 保留 `IONDRVSupport` 的排除项，默认禁用。
- `Booter > Patch`（删掉一条已禁用的 `macOS to hacOS` 残留）
- `Misc > Debug > Target / DisplayLevel / AppleDebug / ApplePanic`（开日志）
- `NVRAM > Add > boot-args`、`csr-active-config`
- `UEFI > APFS > EnableJumpstart`（=true）、`UEFI > Drivers`（去掉 `apfs_aligned.efi`）
- `Misc > Security > ScanPolicy`（=0）、`SecureBootModel`（Disabled）

`ACPI`、`DeviceProperties`、`PlatformInfo`、`NVRAM` 的其余键、`UEFI > Quirks`、`Booter > Quirks`、`Misc > Boot`
**一个字节都没动**，全部保持你 15 包里的值。

---

## 10. 配置和文件校验

从仓库根目录执行 `python3 tools/check-release.py`，检查四份默认配置的基础显示规则、驱动路径、ACPI、USB 映射和文件校验值。使用配套版本的 ocvalidate 复核个人配置。静态检查无法代替实机安装。

## 11. 包与校验值

| 目录 | 内容 |
| --- | --- |
| `EFI-Tahoe-78WW/EFI/` | **仓库里的 macOS 26 包**：里面就是 `BOOT/` + `OC/`，整个 `EFI` 拷到 ESP 根目录即可，不用改名 |
| `EFI-Sequoia-78WW/EFI/` | 同仓库的 macOS 15 包，结构相同 |

放 EFI 分区时，把选中那份的 `EFI` 目录整个拷到分区根目录即可（**不用改名**）；两份**不要同时拷**。

校验（在仓库根目录）：

```powershell
Get-FileHash "EFI-Tahoe-78WW/EFI/OC/config.plist" -Algorithm SHA256
Get-FileHash "EFI-Sequoia-78WW/EFI/OC/config.plist" -Algorithm SHA256
```

---

## 12. 变更记录（2026-10-31 晚）

1. **实机验证通过。** `E:\macos\EFI\EFI`（就是本包）已在这台机器上进 macOS 26 桌面。1401 装驱动时留下的备份
   `config.plist.before-1401-20261031-142644` 与当前 `config.plist` **逐字节相同**，说明驱动要求的设置
   （`IONDRVSupport` 排除、`csr 0x0A43`、那串 boot-args、`SecureBootModel=Disabled`、Lilu + AMFIPass）
   本来就已经齐了，1401 没有需要改的地方。

2. **关闭日志生成。** `Misc > Debug` 改为 `Target=0`、`DisplayLevel=0`、`AppleDebug=false`、`ApplePanic=false`，
   不再往 EFI 分区写 `OC\Logs\opencore-*.txt`。四个 EFI 都改了，每个 `config.plist` 旁边都留了
   `config.plist.before-fix24-<时间戳>` 备份。
   要临时恢复排错，把这四个值改回 `67 / 2147483650 / true / true` 即可。

3. **BE200 驱动换成 `2.4.0_FIX24_20261030`（当晚又升到 `_FIX26_20261031`，见第 5 条）。** macOS 26 的 EFI 用 `AirportItlwm-Tahoe-BE200.kext`，
   macOS 15 的 EFI 用 `AirportItlwm-Sequoia-BE200.kext`。新包 `IOPCIMatch` 自带 `8086:272B`，
   不需要再像以前那样手改 Info.plist。`itlwm_he=1` 已经在 boot-args 里，HE/Wi-Fi 6 开关不用动。

4. **日志复核结论。** 拷贝过来的三份完整日志（13:47 / 14:11 / 14:28 本地时间，OpenCore 记的是 UTC）都走到了
   `EXITBS:START` —— 这是 OpenCore 日志的最后一行，代表已把控制权交给 `boot.efi`，属正常结束；
   途中 `OC: Prelinked blocker (Exclude) result 1 for com.apple.iokit.IONDRVSupport` 命中、
   `CSR:IN 0x0A43` → `CSR:OUT 0x0A43`、`usr\standalone\OS.dmg.root_hash` 正常加载。
   最后一份只有一行 `OC: Failed to drop ACPI 52414D44 (DMAR) - Not Found`，这是**正常现象**：
   BIOS 里关掉 VT-d 之后固件就不提供 DMAR 表，没有东西可丢。

---

5. **（2026-10-31 晚，仓库版）实测补充与结构整理。**

   - **不装 NVIDIA 驱动也能进桌面**，只是 **约 1–3 FPS**（见第 5 节更正）。这意味着"能不能进系统"和"有没有驱动"是两件事：
     进不了 → 查 EFI；进得去但卡成幻灯片 → 装驱动。
   - 仓库结构改为 `EFI-Sequoia-78WW/` + `EFI-Tahoe-78WW/` 两份并列；两份的 ACPI / Booter / DeviceProperties / USB 图 / SMBIOS 完全相同，
     差异只在 Wi-Fi、蓝牙、AppleHDA 这几组 kext 与 `boot-args`。
   - Wi-Fi 升到 **`2.4.0 _FIX31_20261109`**（26 用 `AirportItlwm-Tahoe-BE200`，15 用 `AirportItlwm-Sequoia-BE200`）；这一版修「关联/认证通过但链路不建立、拿不到地址」的端口授权问题，另含 RX 校验、Fast Lane、160→20 降带宽等。
   - **明确：macOS 15 不支持 Wi-Fi 7（EHT/802.11be）**，驱动只到 802.11ax；26 上 EHT/MLO 仍为公测、未实测。
   - `Misc > Debug` 默认关闭（`Target=0`）；排错时改回 `67 / 2147483650 / true / true`。

---

6. **（2026-10-31 晚）蓝牙换成 FixA2DP 版。**

   - `EFI-Tahoe-78WW/EFI/OC/Kexts/BlueToolFixup.kext`：`BE200 stored-key 实验版（39,808 B，`-btlfxbe200key`）` → **FixA2DP 2.7.3（42,464 B，`-btlfxa2dpcheck`）**，修 AirPods「连上但没声」；
   - `boot-args`：去掉 `-btlfxbe200key`，加 `-btlfxa2dpcheck`；`-ibtcompatbeta` 保留；`-btlfxbeta` 在 26.x 上不需要；
   - `IntelBluetoothFirmware-2.5.1` / `IntelBTPatcher-BE200-25x` **不动**（与修复包里的哈希一致）；
   - 回滚：换回旧 `BlueToolFixup.kext`（仓库外备份 `EFI/_backup-bluetooth/BlueToolFixup-BE200-Darwin25-20261016.kext`）并把参数换回 `-btlfxbe200key`；
   - 两个补丁（A2DP 快连门控 / BE200 stored-key）目前没有合并版，只能二选一。

---

## 13. 参考

- [Dortania — macOS 26: Tahoe](https://github.com/dortania/OpenCore-Install-Guide/blob/master/extras/tahoe.md)（Tahoe 支持机型、AppleHDA 移除、`-ibtcompatbeta`、WhateverGreen 注意点）
- [NullMoth NVIDIA Driver](https://github.com/nullmoth/nvidia-macos-driver)（`IONDRVSupport` 排除、`gfxrst=4`、`csr 0x0A43`、NVAccel 分版本）
- 项目自身文档：`EFI\Legion-Y9000P-IAX10H-EFI\docs\EFI-DETAILS.md`、`docs\TROUBLESHOOTING.md`
