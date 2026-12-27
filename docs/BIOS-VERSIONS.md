# BIOS 版本对照：78WW 与 83WW 各用哪份 EFI

本机（Legion Y9000P IAX10H / 83F5 / Ultra 9 275HX）实测了两个 BIOS 版本，**它们对 macOS 的影响完全不同，EFI 不能互换**。

---

## 1. 结论：怎么选

| BIOS 版本 | 用哪份 EFI | 触控板 | 雷电口 USB 3.2 | 关键手段 |
| --- | --- | --- | --- | --- |
| **78WW** | `EFI-Tahoe-78WW/EFI` | ✅ | ✅ | 加载 **`DSDT.aml`**（78WW 预打补丁，已拆 `If (PCHA)`） |
| **83WW** | `EFI-Tahoe-83WW/EFI` | ✅ | ✅ | [原厂 604 字节 APIC](#apic604)、PC02、BAT0、AWAC 和 RHUB 修复 |

macOS 15（`EFI-Sequoia-78WW/`）目前只做了 78WW 的验证；Sequoia 83WW 已提供，尚待实机验证。

---

## 2. 为什么必须分两套：`If (PCHA)` 里装的东西不一样

83WW 的固件把 `Device (PC02)` 和它下面的 I2C 设备收进了 **两层** `If (PCHA)`：

| 层 | 补丁 Find（83WW） | 内容 |
| --- | --- | --- |
| 第一层 | `a0 4e 2f 92 93 PCHA 00 5b 82 43 2f PC02` | `Device (PC02)` 本身 |
| 第二层 | `a0 8e 77 16 92 93 PCHA 00` | `Scope (\_SB.PC02)` 下的 **I2C0 / I2C1 / I2C2** 等设备 |

在 83WW 上把这两层拆掉，`\_SB.PC02.I2C1.TPD0`（触控板）和 `\_SB.PC02.I2C2.SPKR`（两颗 AW88399 功放）就都出来了，可以用。

**但 78WW 的第一层 `If (PCHA)` 块里还包着更多东西**：`UBTC`（USB4/雷电控制器）、`UCM1/UCM2`、`UCH1/UCH2`（Type-C 端口设备）、`UBST`、`DGPB/DGPS`（独显供电）。这些设备的 `_INI` 会去读 `UBSC`（运行期 Region）、`TDC1`、`IPC1`、`STB1` 之类的对象——而这些对象在 macOS 侧并不存在。于是拆开后就是：

```
ACPI Error: Method parse/execution failed [\_SB.UBTC._INI] ... AE_NOT_FOUND
ACPI Error: [UBSC] Namespace lookup failure, AE_NOT_FOUND
ACPI Exception: AE_NOT_FOUND, Could not execute arguments for [UBSC] (Region)
ACPI Error: [TDC1] Namespace lookup failure
... _SB.UCM1._INI / _SB.UCH1 / UBST / DGPB / DGPS ...
```

→ 内核在 `_INI` 阶段陷进去，**开不了机**（2026-11-09 实测，78WW + 83WW 配方）。

78WW 之所以能开，是因为它走的是**另一条路**：把 78WW 整张 DSDT 预打补丁后当附加表加载（`EFI-Tahoe-78WW/EFI/OC/ACPI/DSDT.aml`），`PC02` 在表里就已经是无条件的，且没有触发上面那条 `_INI` 链。

---

## 3. 两套 EFI 的具体差异

| 项目 | `EFI-Tahoe-78WW/`（78WW） | `EFI-Tahoe-83WW/`（83WW） |
| --- | --- | --- |
| `ACPI > Add` | 原有 DSDT 和 10 张 SSDT | 11 张 SSDT，含 `SSDT-RHUB83.aml`，不注入 APIC 或 DSDT |
| `ACPI > Delete` | DMAR | DMAR 和一张 5466 字节的 CB-01 USB SSDT，保留原厂 APIC |
| `ACPI > Patch` | 9 条 | 12 条，含两条 PC02 补丁和 BAT0、AWAC 修复 |
| `UTBMap` `TXHC` | 3 口（`HS01@1`、`SS01@2`、`SS02@3`） | **5 口**（额外 `SS03@4`、`SS04@5`） |
| boot-args | 见 §7 | 26 的两份多 `-ibtcompatbeta`、`gfxrst=4`、`itlwm_he=1`；`TSC_sync_margin=0` 自 2026-11-21 起四份都不带 |
| 其余（kext / Block / Tools / SMBIOS） | 相同 | 相同（蓝牙 **BlueToolFixup Eric 20261206**，仍认 `-btlfxa2dpcheck`；`IntelBTPatcher` 禁用） |

> `EFI-Tahoe-83WW/` **没有**加入核显驱动相关的东西（`XeGfxIntelFB.kext`、`SSDT-DGPU-HYB.aml`、`-nmintelfboff`、`nvfbhidpi=1`、`nvmaxbpc=12`）。本机内屏由独显输出，这套只影响 iGPU/HDMI 音频等场景。

---

## 4. 83WW 变体的来源与验证状态

- 原始 83WW 适配来自 [Ersiter](https://github.com/Ersiter)。保留两条 PC02 补丁和 TXHC 五口映射，原来的 APIC 替换规则已停用。
- 本仓库的处理：以 `EFI-Tahoe-78WW/` 为底，套用 Ersiter 的上述 ACPI 改动与 5 口 USB 映射，**去掉核显部分**，保留我们的蓝牙 A2DP 修复、`Kernel>Block`（`IONDRVSupport` / `AppleEthernetRL`）、`NullMothSafe` 工具、`MacBookPro16,2`；
- **状态：2026-11-09 已在 83WW 上实机验证通过** —— 可正常进桌面，内建触控板与雷电口 USB 3.2 均正常（测试机即本仓库目标机型，BIOS 83WW）。
- **2026-12-14：四份 EFI 都已内置 `LNLUSB4.kext`（雷电 4 / USB4）；83WW 上实测可用（40 Gbps 双通道 + PCIe 隧道）；78WW 已装入但未实测。**

> 验证时的 EFI 与仓库 `EFI-Tahoe-83WW/EFI` **逐字节一致**（204 个共有文件全同，仅 `config.plist` 里多一条"DSDT 禁用"的占位条目，行为等效）。

### 首次在 83WW 上启动的注意事项

1. **保留 `-v`**，方便看是停在哪一步；
2. 若仍同时加载两张 APIC，请确认从当前 EFI 启动。83WW 默认关闭 APIC 注入和删除。
3. 如果卡在 `\_SB.UBTC._INI` 之类：说明这台机器的 83WW 表结构与来源机不同，把 `ACPI > Patch` 里的 `83F5 PC02 declaration before scope (83WW)` 停用，只保留第二条 `83WW PC02 scope (I2C devices) unconditional`；
4. 只要触控板 + 外放**同时**可用，就说明 `PC02` 已经正确就位（两者都挂在它下面）。

---

## 5. 回滚 / 切换

- 78WW ↔ 83WW：**整份 `EFI` 目录替换**（不是只换 config），因为 `ACPI/` 里的文件集合不同（有无 `DSDT.aml`、有无 `APIC-CPU24.aml`）；
- 换完建议进 OpenCore 菜单做一次 **`Reset NVRAM`**；
- BIOS 升级/回退后，重新确认：Secure Boot = Disabled、VT-d 相关按 README 第 6 节、**Thunderbolt Security = No Security 或 SL1**。

---

## 6. 历史尝试记录（为什么不再试"通用补丁"）

| 时间 | 尝试 | 结果 |
| --- | --- | --- |
| 2026-11-02 | 83WW + 78WW 预打补丁 DSDT + 配置层 PC02 补丁 | `\_SB.UBTC._INI` / `UBSC` 连锁，**卡死** |
| 2026-11-02 | 83WW + 强制 `TPD0._STA = 0x0F` | 能进系统，但 **USB-C 口状态被破坏**（U 盘不识别） |
| 2026-11-05 | 83WW + 自建 `SSDT-TPD1`（`\_SB.PC02.I2C1` 下新设备） | `Scope` 引用触发 PC02 子树，**雷电 USB 3.2 又失效** |
| 2026-11-09 | 78WW + 83WW 配方（两条 PC02 + APIC 替换） | **开不了机**，见 §2 的 `UBTC` 连锁 |
| 2026-11-09 | **83WW + 83WW 配方**（本仓库 `EFI-Tahoe-83WW/`） | **通过**：进桌面、触控板可用、雷电口 USB 3.2 正常 |

结论：**`PC02` 能不能打开，由 BIOS 版本决定子树内容；不是补丁写法问题。** 78WW 走 DSDT，83WW 走补丁，两套并存。

---

## 7. 致谢

- **Ersiter**（<https://github.com/Ersiter>）：提供 **BIOS 83WW 的修复方案**（`APIC-CPU24` 替换、两条 PC02 补丁、`TXHC` 5 口 USB 映射）。本仓库 `EFI-Tahoe-83WW/` 即在其基础上整理；同时也感谢其 ALC287 共享 DAC 分支、`AW88399Driver` 与 BE200 Wi-Fi 驱动（见 [THIRD-PARTY.md](../THIRD-PARTY.md)）。

<a id="usb14"></a>
## 83WW 的 14 口 USB 映射（Tahoe 实测；Sequoia 同配置待验证）

2026-12-27 在 Y9000P IAX10H、83WW、macOS 26.7.3 (25G342) 上重启验证。**两份 83WW（Sequoia + Tahoe）现均精简 XHCI、XHC2 为 14 项并关闭 `Kernel → Quirks → XhciPortLimit`**：Tahoe 26.7.3 已实测；Sequoia 15 同步同一 `UTBMap` 与开关，尚未实机验证。本次实机匹配的是 XHCI。两份 78WW 仍各有 24 项并保留补丁。

| 控制器 | 逻辑节点 | 观察结果 |
|---|---|---|
| XHCI | HS02、HS03、HS04 | Idea5003、Lenovo Lighting、ITE 8258 |
| XHCI | HS11、HS14 | 内置 UVC 摄像头和 Intel 蓝牙均被识别，蓝牙已开启。未测试摄像头画面 |
| XHCI | HS01、HS06、HS07、HS08、HS10 | 接收器、键盘等外接设备成功枚举 |
| XHCI | SS02 | USB-C，10 Gbps |
| XHCI | SS03、SS04、SS05 | USB-A，分别为 10、5、5 Gbps |
| TXHC | SS01 | USB-C，10 Gbps |

使用同一硬盘盒测试。两个 USB-C 口正反插复测均为 10 Gbps。快速换插曾出现 480 Mbps，等待后重插恢复。表中为最高协商速率，未测持续吞吐、长期睡眠唤醒或雷电协议。

`port-count` 按[最高端口编号](https://github.com/USBToolBox/tool/blob/master/base.py#L585-L616)填写。XHCI 实际枚举 14 项，最高端口 SS05 编号为 21。两份 83WW 的 TXHC 声明 5 项，最高编号由旧配置的 3 校正为 5。Tahoe 实机只枚举 TXHC HS01、SS01、SS02。TXHC SS03、SS04 仍保留，不能与 XHCI 的同名节点混用。Sequoia 83WW 已同步同一套映射（XHCI/XHC2 各 14 项、TXHC 5 项，`XhciPortLimit=false`），待 15 实机验证。

### 升级与回退

1. 先备份原 EFI，在可启动的备用 U 盘上测试。从旧版 83WW（Tahoe 或 Sequoia）升级此项时，同时替换 `EFI/OC/Kexts/UTBMap.kext` 并将个人配置中的 `XhciPortLimit` 设为 false，保留个人机型信息。不要直接覆盖个人配置。
2. 从测试盘启动后运行 `python3 tools/check-usb.py EFI-Tahoe-83WW`。确认 XHCI 的 14 个节点均出现，逐口验证 USB 2.0、3.x、Type-C 正反插、内置设备及唤醒。每次拔移动硬盘前请先安全推出。
3. 如有回归，从原启动盘启动，配套恢复备份中的 UTBMap 和 config.plist。Sequoia 15 的这份映射未经实机验证，建议先在备用 U 盘启动并跑 `python3 tools/check-usb.py EFI-Sequoia-83WW`。

<a id="apic604"></a>
## 83WW 的 604 字节原厂 APIC 配置

Sequoia 和 Tahoe 的现有 83WW 目录已包含同一组 ACPI 补丁。Sequoia 的两份配置也保持一致。Wi-Fi、USB 映射、内核参数及显卡设置仍按系统区分。**Tahoe 26.7.3 已实机启动，Sequoia 仅通过静态检查。**

### 安装前检查

从仓库根目录运行以下只读命令。使用未经 OpenCore 修改的固件导出，目录应含 APIC.aml、DSDT.aml 和 25 张 SSDT，USB 表名为 SSDT20.aml。工具检查三张关键表的 SHA-256，并核对 USB 表删除条件只命中一次。不要公开原始导出，MSDM 可能含产品密钥。

```sh
python3 tools/check-83ww-acpi.py ~/Desktop/ACPIs
```

固件导出地址变化也可能造成哈希不同。校验失败、原厂 APIC 长度为 856 字节或 USB 表不匹配时，请保留可启动备份并重新核对。替换表会随配置加载，原 USB 表未被删除时可能产生重名节点。旧的 856 字节配置保存在 [历史提交](https://github.com/wsjj-official/EFI-2025Y9000P/tree/37e2db3f4d3638bf0efb6ae4baddd0c65b2229d2)。不要把 83WW 补丁用于 78WW。

请使用所选系统目录内配套的配置和 ACPI 文件。保留自己的 SMBIOS 信息，先用可回退的启动盘测试。需要回退时恢复完整备份。

### 改动及验证范围

- 关闭 APIC 删除和注入，保留 604 字节原表。两份 83WW 现都使用 14 口 XHCI/XHC2 映射（Tahoe 已实测，Sequoia 同配置待 15 实机验证）。
- 两条等长补丁仅匹配 672147 字节、OEM 表 ID 为 CB-01 的 DSDT。BAT0._STA 初始化 Local0，AWAC 前插入 NoOp 以分开旧解释器合并的相邻代码块。
- 仅删除一张 5466 字节的 CB-01 SSDT，配套加载 6179 字节的 SSDT-RHUB83.aml。此表来自该固件的 SSDT20，保留端口定义，在 27 个端口作用域前检查节点是否存在。
- 本机 macOS 26.7.3 重启后只记录一张 APIC，24 个活跃处理器。BAT0、PC02 和 RHUB.HS01 异常未复现，AppleRTC、摄像头、蓝牙、触控板和两路功放均已识别。雷电口以 USB 模式连接移动硬盘协商到 10 Gbps。系统仍有 _GPE 和 NVIDIA _DSM 警告。尚未复测全部接口、雷电隧道、冷启动、拔插电源和睡眠唤醒。EC 未就绪时补丁可能暂报电池不存在。
