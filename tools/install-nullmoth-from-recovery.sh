#!/bin/bash
# install-nullmoth-from-recovery.sh
#
# 在 macOS Recovery 里把 NullMoth 驱动装进「已安装但进不去系统」的卷，重启后即由 NVRMFB 接管内屏。
# 不需要图形界面，不需要在目标系统里跑命令。
#
# 用法（Recovery → 实用工具 → 终端）：
#   sh "/Volumes/<U盘>/tools/install-nullmoth-from-recovery.sh"
#
# 可选参数：
#   --stick DIR      U 盘里含 nm/ 的卷（默认自动找 /Volumes/*/nm）
#   --data  DIR      目标数据卷挂载点（默认按 APFS Role: Data 自动找）
#   --system DIR     目标系统卷挂载点（默认按 BootKernelExtensions.kc 自动找）
#   --daemon-only    跳过直接重建内核集合，只装首启任务
#   --nvaccel-major N 强制 NVAccel 的主版本（默认读目标系统的 ProductVersion）
#
# 它做三件事：
#   1) 把 kext / GPUBundles / 固件 复制到目标卷（数据卷，可写）；
#   2) 尝试用 kmutil 给目标卷直接重建 AuxiliaryKernelExtensions.kc（最理想：重启即生效）；
#   3) 第 2 步不行时，退回首启 LaunchDaemon（目标系统第一次启动时自己装）。
#
# 全程只写目标「数据卷」，不碰系统卷快照；失败不会让系统无法启动（最坏是维持现状）。

set -u
PATH=/usr/bin:/bin:/usr/sbin:/sbin
export PATH

say()  { printf '\n== %s\n' "$*"; }
info() { printf '   %s\n' "$*"; }
warn() { printf '   !! %s\n' "$*"; }
die()  { printf '\nSTOP: %s\n' "$*"; exit 1; }

STICK=""; DATA=""; SYSV=""; DAEMON_ONLY=0; MAJ=""

while [ $# -gt 0 ]; do
  case "$1" in
    --stick)  STICK="${2:-}"; shift 2;;
    --data)   DATA="${2:-}";  shift 2;;
    --system) SYSV="${2:-}";  shift 2;;
    --daemon-only) DAEMON_ONLY=1; shift;;
    --nvaccel-major) MAJ="${2:-}"; shift 2;;
    *) die "unknown option: $1";;
  esac
done

# ---------------------------------------------------------------- 0. 前置检查
say "0. 环境"
[ "$(id -u)" = 0 ] || die "请以 root 运行（Recovery 终端默认就是 root）"
command -v diskutil >/dev/null || die "没有 diskutil，这不像 macOS Recovery"
HAS_KMUTIL=0; command -v kmutil >/dev/null && HAS_KMUTIL=1
info "kmutil: $([ $HAS_KMUTIL = 1 ] && echo 可用 || echo 不可用)"
info "sqlite3: $(command -v sqlite3 >/dev/null && echo 可用 || echo 不可用)"

# ---------------------------------------------------------------- 1. U 盘
say "1. 定位 U 盘上的 nm/"
if [ -z "$STICK" ]; then
  for v in /Volumes/*; do
    [ -f "$v/nm/nullmoth-nvidia-2.9.tar.gz" ] && STICK="$v"
  done
fi
[ -n "$STICK" ] && [ -f "$STICK/nm/nullmoth-nvidia-2.9.tar.gz" ] \
  || die "找不到 U 盘上的 nm/nullmoth-nvidia-2.9.tar.gz（用 --stick 指定挂载点）"
info "U 盘: $STICK"

# ---------------------------------------------------------------- 2. 目标数据卷
say "2. 定位目标卷"
if [ -z "$DATA" ]; then
  devs=$(diskutil apfs list 2>/dev/null | sed -n 's/.*APFS Volume Disk (Role): *\(disk[0-9]*s[0-9]*\) (Data).*/\1/p')
  for dev in $devs; do
    mp=$(diskutil info "$dev" 2>/dev/null | sed -n 's/^ *Mount Point: *//p')
    if [ -z "$mp" ]; then diskutil mount "$dev" >/dev/null 2>&1; mp=$(diskutil info "$dev" 2>/dev/null | sed -n 's/^ *Mount Point: *//p'); fi
    case "$mp" in ''|/|/System/Volumes/*) continue;; esac
    if [ -d "$mp/private/var/db" ]; then
      if ( : > "$mp/.nm_write_test" ) 2>/dev/null; then rm -f "$mp/.nm_write_test"; DATA="$mp"; break; fi
    fi
  done
fi
[ -n "$DATA" ] && [ -d "$DATA/private/var/db" ] || die "没有找到可写的 macOS 数据卷（FileVault 开着的话先在磁盘工具里解锁）"
( : > "$DATA/.nm_write_test" ) 2>/dev/null || die "数据卷 $DATA 不可写"
rm -f "$DATA/.nm_write_test"
info "数据卷: $DATA"

if [ -z "$SYSV" ]; then
  for v in /Volumes/*; do
    [ "$v" = "$DATA" ] && continue
    if [ -f "$v/System/Library/KernelCollections/BootKernelExtensions.kc" ]; then SYSV="$v"; break; fi
  done
fi
[ -n "$SYSV" ] && [ -f "$SYSV/System/Library/KernelCollections/BootKernelExtensions.kc" ] \
  || die "没有找到配对系统卷（找不到 BootKernelExtensions.kc）"
info "系统卷: $SYSV"

# ---------------------------------------------------------------- 3. 版本 / 显卡
say "3. 目标系统与显卡"
VER=$(/usr/libexec/PlistBuddy -c 'Print :ProductVersion' "$SYSV/System/Library/CoreServices/SystemVersion.plist" 2>/dev/null)
BUILD=$(/usr/libexec/PlistBuddy -c 'Print :ProductBuildVersion' "$SYSV/System/Library/CoreServices/SystemVersion.plist" 2>/dev/null)
[ -n "$VER" ] || die "读不出目标系统的版本"
if [ -z "$MAJ" ]; then MAJ="${VER%%.*}"; fi
case "$MAJ" in 15|26) ;; *) die "这个驱动只支持 macOS 15 / 26（目标卷是 $VER）";; esac
info "目标系统: $VER ($BUILD)  -> 使用 kexts/$MAJ 的 NVAccel"

GPUCOUNT=$(ioreg -l -w0 2>/dev/null | grep -c '0x10de\|"vendor-id"=<00 00 de 10>' || true)
info "ioreg 里 10DE 相关行数: ${GPUCOUNT:-0}（0 说明独显不在总线上）"
[ "${GPUCOUNT:-0}" -gt 0 ] || warn "没在 ioreg 里看到 10DE 设备；如果独显被 BIOS 关掉，驱动装上也不会接管屏幕"

# ---------------------------------------------------------------- 4. 解包 + 复制
say "4. 解包并复制到目标卷"
WORK="$DATA/Users/Shared/nm"
mkdir -p "$WORK" || die "无法创建 $WORK"
if [ ! -f "$WORK/pkgroot/install.sh" ]; then
  tar -xzf "$STICK/nm/nullmoth-nvidia-2.9.tar.gz" -C "$WORK" || die "解包失败（U 盘上的 tar 可能没拷全）"
fi
PKG="$WORK/pkgroot"
[ -d "$PKG/Library/Extensions" ] || die "$PKG 不完整（没有 Library/Extensions）"

FW_SRC="$STICK/nm/nvfw"
[ -d "$FW_SRC" ] || FW_SRC="$PKG/Users/Shared/nvfw"
[ -d "$FW_SRC" ] || die "找不到 GSP 固件（U 盘 nm/nvfw 或 pkgroot/Users/Shared/nvfw）"

EXT="$DATA/Library/Extensions"; GB="$DATA/Library/GPUBundles"; FW="$DATA/Library/NullMoth/nvfw"
mkdir -p "$EXT" "$GB" "$DATA/Library/NullMoth" || die "无法创建目标目录"

for k in NVRM NVAccel NVRMFB NVRMAGDC; do
  src="$PKG/Library/Extensions/$k.kext"
  [ -d "$src" ] || src="$PKG/Library/NullMoth/kexts/$MAJ/$k.kext"
  [ -d "$src" ] || die "包里缺少 $k.kext"
  rm -rf "$EXT/$k.kext"
  ditto "$src" "$EXT/$k.kext" || die "复制 $k.kext 失败"
done
# NVAccel 必须用与目标系统同版本的那份
if [ -d "$PKG/Library/NullMoth/kexts/$MAJ/NVAccel.kext" ]; then
  rm -rf "$EXT/NVAccel.kext"
  ditto "$PKG/Library/NullMoth/kexts/$MAJ/NVAccel.kext" "$EXT/NVAccel.kext" || die "复制 $MAJ 版 NVAccel 失败"
  info "NVAccel: 使用 kexts/$MAJ"
fi

for b in NVMTLDriver.bundle nvmtl nvmtl-allow.txt; do
  [ -e "$PKG/Library/GPUBundles/$b" ] || { warn "包里没有 GPUBundles/$b"; continue; }
  rm -rf "$GB/$b"
  ditto "$PKG/Library/GPUBundles/$b" "$GB/$b" || die "复制 $b 失败"
done
[ -d "$PKG/Library/NullMoth/kexts" ] && ditto "$PKG/Library/NullMoth/kexts" "$DATA/Library/NullMoth/kexts"
rm -rf "$FW"; mkdir -p "$FW"; ditto "$FW_SRC" "$FW" || die "复制固件失败"

chown -R root:wheel "$EXT/NVRM.kext" "$EXT/NVAccel.kext" "$EXT/NVRMFB.kext" "$EXT/NVRMAGDC.kext" 2>/dev/null
chmod -R go-w,a+rX "$EXT/NVRM.kext" "$EXT/NVAccel.kext" "$EXT/NVRMFB.kext" "$EXT/NVRMAGDC.kext" 2>/dev/null
chown -R root:wheel "$GB" "$DATA/Library/NullMoth" 2>/dev/null
chmod -R go-w,a+rX "$GB" 2>/dev/null
[ -f "$GB/nvmtl-allow.txt" ] && chmod 644 "$GB/nvmtl-allow.txt"
for d in "$GB/nvmtl/aircache" "$GB/nvmtl/spvcache"; do
  mkdir -p "$d" 2>/dev/null; chown -R _windowserver:wheel "$d" 2>/dev/null; chmod 755 "$d" 2>/dev/null
done
info "kext: $(ls -1 "$EXT" | grep -c kext) 个 | 固件: $(ls -1 "$FW"/*/* 2>/dev/null | wc -l | tr -d ' ') 个文件"

# ---------------------------------------------------------------- 5. 直接重建目标卷的内核集合
BUILT=0
if [ "$DAEMON_ONLY" = 0 ] && [ "$HAS_KMUTIL" = 1 ]; then
  say "5. 给目标卷重建辅助内核集合"
  KC_DIR="$DATA/Library/KernelCollections"; AOUT="$KC_DIR/AuxiliaryKernelExtensions.kc"
  mkdir -p "$KC_DIR"
  [ -f "$AOUT" ] && cp -p "$AOUT" "$AOUT.before-nullmoth" && info "已备份旧 AuxKC"
  NEW="$KC_DIR/AuxiliaryKernelExtensions.kc.nm-new"
  rm -f "$NEW"
  set -- create -n aux -z --allow-missing-kdk \
      --volume-root "$DATA" \
      --kernel "$SYSV/System/Library/Kernels/kernel" \
      -B "$SYSV/System/Library/KernelCollections/BootKernelExtensions.kc" \
      -S "$SYSV/System/Library/KernelCollections/SystemKernelExtensions.kc" \
      --repository "$EXT" -A "$NEW"
  KMLOG="$WORK/kmutil-create.log"
  : > "$KMLOG"
  info "kmutil $*"
  if kmutil "$@" >> "$KMLOG" 2>&1; then
    tail -20 "$KMLOG"
    if [ -f "$NEW" ] && kmutil inspect -a x86_64 -A "$NEW" 2>/dev/null | grep -q 'com.nullmoth.NVRM'; then
      n=$(kmutil inspect -a x86_64 -A "$NEW" 2>/dev/null | grep -c 'com.nullmoth\.')
      info "新集合里的 com.nullmoth.* 条目: $n"
      if [ "$n" -ge 4 ]; then
        mv "$NEW" "$AOUT" && BUILT=1 && info "已写入 $AOUT（重启后生效）"
      else
        warn "集合里只找到 $n 条 nullmoth（期望 4）：多半是 kext 审批被过滤，改用首启任务"
        rm -f "$NEW"
      fi
    else
      warn "新集合里没有 NVRM，放弃直接安装"
      rm -f "$NEW"
    fi
  else
    warn "kmutil 构建失败（日志: $KMLOG）"
    tail -20 "$KMLOG"
    rm -f "$NEW"
  fi
fi

# ---------------------------------------------------------------- 6. 首启任务（兜底）
if [ "$BUILT" = 0 ]; then
  say "6. 安装首启任务（目标系统第一次启动时自己装）"
  # 自给自足：运行时脚本和 LaunchDaemon 都在这里生成，不依赖 U 盘上是否有现成文件
  cat > "$WORK/run.sh" <<'EOS'
#!/bin/bash
exec >>/Users/Shared/nm/install.log 2>&1
echo "=== $(date) start ==="
sleep 90
cd /Users/Shared/nm/pkgroot || exit 1
./install.sh
rc=$?
echo "=== $(date) exit=$rc ==="
rm -f /Library/LaunchDaemons/com.user.nminstall.plist
exit $rc
EOS
  chmod 755 "$WORK/run.sh"

  cat > "$WORK/com.user.nminstall.plist" <<'EOP'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>com.user.nminstall</string>
	<key>ProgramArguments</key>
	<array>
		<string>/bin/bash</string>
		<string>/Users/Shared/nm/run.sh</string>
	</array>
	<key>RunAtLoad</key>
	<true/>
	<key>StandardOutPath</key>
	<string>/Users/Shared/nm/launchd.out</string>
	<key>StandardErrorPath</key>
	<string>/Users/Shared/nm/launchd.err</string>
</dict>
</plist>
EOP

  mkdir -p "$DATA/Library/LaunchDaemons"
  cp "$WORK/com.user.nminstall.plist" "$DATA/Library/LaunchDaemons/"
  chown -R root:wheel "$WORK" "$DATA/Library/LaunchDaemons/com.user.nminstall.plist"
  chmod 755 "$WORK/run.sh"
  chmod 644 "$DATA/Library/LaunchDaemons/com.user.nminstall.plist"
  info "任务已写入 $DATA/Library/LaunchDaemons/com.user.nminstall.plist"
  info "第一次正常启动会等 90 秒后执行 install.sh，日志: $WORK/install.log"
fi

# ---------------------------------------------------------------- 7. 汇总
say "7. 完成"
info "数据卷: $DATA"
info "系统卷: $SYSV"
info "方式  : $([ "$BUILT" = 1 ] && echo '直接写入 AuxKC（重启即生效）' || echo '首启任务（重启后 90 秒自动安装）')"
cat <<EOF

下一步：
  1) 把 ESP 的 config.plist 换成 Block 里含 IONDRVSupport 的那份（EFI-Tahoe-83WW 的默认配置），
     并确认 boot-args 有 nvfb=1 nvaccel=1 nvfbheads=4。
  2) 重启，选 macOS。
     - 直接写入 AuxKC：这次启动就应该由 NVRMFB 点亮内屏（第一次会慢，等）。
     - 首启任务：这次仍然黑屏，等约 90 秒让它装完，再重启一次。
  3) 装完进桌面后清理音频冲突：
       sudo rm -rf /Library/Extensions/NMXAudio.kext && sudo kmutil install --update-all
EOF
exit 0
