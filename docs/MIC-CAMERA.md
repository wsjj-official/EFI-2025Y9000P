# 麦克风、摄像头没有授权弹窗怎么办

**macOS 26 Tahoe，78WW 和 83WW 均适用。** 以下按钮名称按 1401 Mac 版 3.4.1 核对。首次安装请先装好 NVIDIA 驱动并重启，**不要提前手动删除启动参数**。

## 先确认是哪种情况

1. 打开「系统设置 → 声音 → 输入」，确认能选到麦克风。再到「系统信息 → 摄像头」确认摄像头已识别。设备缺失时先检查硬件开关、声卡和 USB 映射。
2. 用需要授权的第三方应用发起一次语音测试和视频预览。出现系统询问时，按需允许。再到「系统设置 → 隐私与安全性 → 麦克风 / 摄像头」分别查看应用开关。应用尚未请求权限时，列表可能为空。网页还要检查浏览器的网站权限。
3. 如果已发起请求却没有弹窗，列表也一直为空，检查下方的代码签名设置。该问题可能与关闭 AMFI 后系统拒绝显示授权提示有关。已有应用开关但被关闭时，直接打开对应开关并重启应用即可。

## 用 1401 恢复系统授权弹窗

两份 Tahoe EFI 均已启用 `NMTrust.kext`。它用于让 macOS 在检查代码签名时仍能加载 NullMoth 自己的驱动文件。**EFI 里有这个文件，不代表代码签名已经恢复。** 不需要自行给显卡驱动签名或另装 AMFIAnchor。

**切换前**，备份当前可启动的完整 EFI，准备可用的恢复 U 盘。若装过 OCLP 系统根补丁、修改过 Wi-Fi 系统框架，或多个 macOS 共用一份启动配置，请先确认兼容性。已有[博通 Wi-Fi 根补丁导致启动失败的报告](https://github.com/nullmoth/nvidia-macos-driver/issues/726)。

1. 用 1401 安装或更新与 Tahoe 匹配的 NVIDIA 驱动，重启一次。已能正常使用显卡加速的用户可直接打开 1401。保持本次启动所用的 U 盘或硬盘连接，确认 1401 选中了正确的 EFI。
2. 在 **This Mac** 首页找到 **Security: one step left**，点击 **Switch code signing on**。核对变更并按提示授权。若已经显示 **Code signing** 和 **Switch off**，先阅读状态说明。提示等待重启就重启，已开启则直接验证，勿点击关闭。
3. 重启电脑，再次打开 1401，确认代码签名已开启，显卡加速仍正常。
4. 彻底退出 QQ、微信等应用后重新打开，分别发起录音和视频预览。允许所需权限，在系统设置里确认开关，再检查录音回放、视频画面和音频输入设备。

> **注意按钮区别**　1401 3.4.1 的「Tools · Mount EFI → Microphone and camera → Allow an app...」会涉及麦克风、摄像头和屏幕录制三项授权。要恢复由 macOS 逐项询问的行为，请使用上面的代码签名开关。

## 1401 会改什么

在未打 OCLP 根补丁的常规配置中，1401 会备份配置、保留 NMTrust、停用 AMFIPass，并从 OpenCore 的 `boot-args` 移除以下三项，同时尝试更新 NVRAM。这里仅列出参数供核对，无需复制执行。

```text
amfi_get_out_of_my_way=0x1
amfi=0x80
ipc_control_port_options=0
```

不要为此改动 ACPI、IONDRVSupport 或其他显卡参数。更新 EFI 时保留 1401 的改动，直接覆盖仓库默认配置会重新带回上述参数。抹盘重装后请重新完成驱动安装和首次启动检查。

## 没有按钮或重启后仍无弹窗

在终端执行以下只读检查，无需管理员权限。

```sh
sysctl debug.nmtrust_routed debug.nmtrust_hashes debug.nmtrust_allowed
sysctl -n kern.bootargs | tr ' ' '\n' | grep -E '^(amfi_get_out_of_my_way|amfi|ipc_control_port_options)='
```

- 1401 3.4.1 的基本条件为 `routed = 2`、`hashes ≥ 1`、`allowed ≥ 1`。这些数值表示 NMTrust 已工作，不能单独证明系统签名检查已开启。数值缺失或不满足时，先确认从正确的 EFI 启动并用 1401 检查驱动安装，不要强删参数。
- 切换成功并重启后，第二条命令应无输出。若仍有参数，先确认 1401 修改的 EFI 与实际启动盘一致。
- 若签名已开启但仍无提示，检查屏幕使用时间限制、应用版本、是否启动了不同位置的应用副本，以及浏览器的网站权限。不要直接清空隐私数据库。
- **回退**　还能进入桌面时，在 1401 的「This Mac → Code signing」点击 **Switch off**，按提示重启。无法进入系统时，用预先准备的启动盘引导，恢复切换前的完整 EFI。

**macOS 15 Sequoia** 的两份 EFI 均未集成 NMTrust。1401 3.4.1 的此项功能仅面向 macOS 26。不要照搬 Tahoe 的签名设置到 15。

本仓库已核对 1401 3.4.1 的界面、脚本与 EFI 配置。在 macOS 26 Tahoe（83WW）上，使用 1401 App 开启代码签名后，麦克风与摄像头均已实测可用。切换后仍需检查显卡加速。

更多说明见 [1401 3.3 更新说明](https://github.com/nullmoth/1401/blob/main/CHANGELOG.md) · [1401 安装脚本](https://github.com/nullmoth/1401/blob/main/mac/Resources/nullmoth-setup.sh) · [Apple 麦克风排查](https://support.apple.com/zh-cn/102071) · [Apple 摄像头排查](https://support.apple.com/zh-cn/102437)
