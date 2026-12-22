#!/bin/bash
# recovery-setup-26.sh — 在 macOS Recovery 里一次性完成三件事：
#   1) 给目标卷腾出空间（RDR 恢复出来的 APFS 容器往往只占镜像大小，容器外还有未分配空间）；
#   2) 造一个管理员账号（含自动登录），跳过画不出来的设置界面 / 登录窗口；
#   3) 把 NullMoth 驱动装进目标卷：优先直接给目标卷重建 AuxKC，失败则退回首启任务。
#
# 用法（Recovery → 实用工具 → 终端）：
#   sh "/Volumes/<U盘>/tools/recovery-setup-26.sh"
#
# 可选参数：
#   --stick DIR        含 nm/ 的 U 盘挂载点（默认自动找）
#   --data DIR         目标数据卷挂载点（默认按 APFS Role: Data 自动找）
#   --system DIR       目标系统卷挂载点（默认按 BootKernelExtensions.kc 自动找）
#   --user NAME        账号短名（默认交互询问）
#   --name "FULL NAME" 全名（默认同短名）
#   --no-autologin     不写自动登录（默认写，因为登录窗口也可能画不出来）
#   --no-space         不尝试扩容
#   --no-driver        只造账号，不装驱动
#   --no-account       只装驱动，不造账号
#   --nvaccel-major N  强制 NVAccel 主版本（默认读目标系统版本）
#
# 只写目标卷的数据卷；任何一步失败都不会让系统无法启动（最坏维持现状）。

set -u
PATH=/usr/bin:/bin:/usr/sbin:/sbin
export PATH

say()  { printf '\n== %s\n' "$*"; }
info() { printf '   %s\n' "$*"; }
warn() { printf '   !! %s\n' "$*"; }
die()  { printf '\nSTOP: %s\n' "$*"; exit 1; }

STICK=""; DATA=""; SYSV=""; SHORT=""; FULL=""; AUTOLOGIN=1
DO_SPACE=1; DO_DRIVER=1; DO_ACCOUNT=1; MAJ=""

while [ $# -gt 0 ]; do
  case "$1" in
    --stick) STICK="${2:-}"; shift 2;;
    --data) DATA="${2:-}"; shift 2;;
    --system) SYSV="${2:-}"; shift 2;;
    --user) SHORT="${2:-}"; shift 2;;
    --name) FULL="${2:-}"; shift 2;;
    --no-autologin) AUTOLOGIN=0; shift;;
    --no-space) DO_SPACE=0; shift;;
    --no-driver) DO_DRIVER=0; shift;;
    --no-account) DO_ACCOUNT=0; shift;;
    --nvaccel-major) MAJ="${2:-}"; shift 2;;
    *) die "unknown option: $1";;
  esac
done

[ "$(id -u)" = 0 ] || die "请以 root 运行（Recovery 终端默认就是 root）"

# ============================================================ 1. 定位
say "1. 定位 U 盘 / 数据卷 / 系统卷"
if [ -z "$STICK" ]; then
  for v in /Volumes/*; do [ -f "$v/nm/nullmoth-nvidia-2.9.tar.gz" ] && STICK="$v"; done
fi
if [ "$DO_DRIVER" = 1 ]; then
  [ -n "$STICK" ] && [ -f "$STICK/nm/nullmoth-nvidia-2.9.tar.gz" ] \
    || die "找不到 U 盘上的 nm/nullmoth-nvidia-2.9.tar.gz（用 --stick 指定）"
  info "U 盘: $STICK"
fi

if [ -z "$DATA" ]; then
  for dev in $(diskutil apfs list 2>/dev/null | sed -n 's/.*APFS Volume Disk (Role): *\(disk[0-9]*s[0-9]*\) (Data).*/\1/p'); do
    mp=$(diskutil info "$dev" 2>/dev/null | sed -n 's/^ *Mount Point: *//p')
    if [ -z "$mp" ]; then diskutil mount "$dev" >/dev/null 2>&1; mp=$(diskutil info "$dev" 2>/dev/null | sed -n 's/^ *Mount Point: *//p'); fi
    case "$mp" in ''|/|/System/Volumes/*) continue;; esac
    [ -d "$mp/private/var/db" ] || continue
    if ( : > "$mp/.rs26_test" ) 2>/dev/null; then rm -f "$mp/.rs26_test"; DATA="$mp"; break; fi
  done
fi
[ -n "$DATA" ] && [ -d "$DATA/private/var/db" ] || die "找不到可写的 macOS 数据卷（FileVault 开着的话先在磁盘工具里解锁）"
( : > "$DATA/.rs26_test" ) 2>/dev/null || die "数据卷 $DATA 不可写"
rm -f "$DATA/.rs26_test"
info "数据卷: $DATA"

if [ -z "$SYSV" ]; then
  for v in /Volumes/*; do
    [ "$v" = "$DATA" ] && continue
    [ -f "$v/System/Library/KernelCollections/BootKernelExtensions.kc" ] && { SYSV="$v"; break; }
  done
fi
[ -n "$SYSV" ] && [ -f "$SYSV/System/Library/KernelCollections/BootKernelExtensions.kc" ] \
  || die "找不到配对系统卷（没有 BootKernelExtensions.kc）"
info "系统卷: $SYSV"

VER=$(/usr/libexec/PlistBuddy -c 'Print :ProductVersion' "$SYSV/System/Library/CoreServices/SystemVersion.plist" 2>/dev/null)
[ -n "$VER" ] || die "读不出目标系统版本"
[ -z "$MAJ" ] && MAJ="${VER%%.*}"
info "目标系统: $VER（NVAccel 用 kexts/$MAJ）"

# ============================================================ 2. 空间
if [ "$DO_SPACE" = 1 ]; then
  say "2. 检查可用空间"
  free_mb=$(( $(df -k "$DATA" | awk 'NR==2 {print $4}') / 1024 ))
  total_mb=$(( $(df -k "$DATA" | awk 'NR==2 {print $2}') / 1024 ))
  info "数据卷: 总 ${total_mb} MB / 可用 ${free_mb} MB"
  if [ "$free_mb" -lt 10240 ]; then
    cont=$(diskutil info "$DATA" 2>/dev/null | sed -n 's/^ *APFS Container: *//p')
    [ -n "$cont" ] || cont=$(diskutil info "$DATA" 2>/dev/null | sed -n 's/^ *Part of Whole: *//p')
    if [ -n "$cont" ]; then
      info "可用空间不足 10 GB，尝试把容器 $cont 扩到整盘（不动数据）"
      diskutil apfs resizeContainer "$cont" 0 2>&1 | tail -5
      free_mb=$(( $(df -k "$DATA" | awk 'NR==2 {print $4}') / 1024 ))
      info "扩容后可用: ${free_mb} MB"
    else
      warn "没解析出容器标识符，跳过扩容"
    fi
  fi
  [ "$free_mb" -ge 3072 ] || warn "可用空间仍然只有 ${free_mb} MB，重建内核集合可能会失败"
fi

# ============================================================ 3. 账号
if [ "$DO_ACCOUNT" = 1 ]; then
  say "3. 管理员账号"
  NODE="$DATA/private/var/db/dslocal/nodes/Default"
  if [ -e "$DATA/private/var/db/.AppleSetupDone" ]; then
    info "已有 .AppleSetupDone：设置阶段已完成，跳过建号"
  elif [ ! -d "$NODE/users" ]; then
    warn "目标卷还没有本地账号数据库，跳过建号（系统可能还没跑到第一步）"
  else
    existing=""
    for f in "$NODE"/users/*.plist; do
      [ -f "$f" ] || continue
      id=$(dscl -f "$NODE" localhost -read "/Local/Default/Users/$(basename "$f" .plist)" UniqueID 2>/dev/null | awk '{print $2}')
      case "$id" in ''|*[!0-9]*) continue;; esac
      [ "$id" -ge 501 ] && [ "$id" -lt 1000 ] && existing="$(basename "$f" .plist)"
    done
    if [ -n "$existing" ]; then
      info "已有普通账号（$existing），跳过建号；如需自动登录请手动在系统里设置"
    else
      if [ -z "$SHORT" ]; then printf "   账号短名（小写、无空格，如 alex）: "; read -r SHORT; fi
      printf '%s' "$SHORT" | LC_ALL=C grep -qE '^[a-z][a-z0-9._-]{0,30}$' \
        || die "账号名不合法（小写字母开头，只能含字母数字 . _ -，≤31 字符）"
      case "$SHORT" in root|daemon|nobody|guest) die "这个用户名系统自己用";; esac
      if [ -z "$FULL" ]; then printf "   全名（回车同短名）: "; read -r FULL; fi
      [ -n "$FULL" ] || FULL="$SHORT"
      printf "   密码: "; stty -echo 2>/dev/null; read -r PW; stty echo 2>/dev/null; echo
      printf "   再输一次: "; stty -echo 2>/dev/null; read -r PW2; stty echo 2>/dev/null; echo
      [ "$PW" = "$PW2" ] || die "两次密码不一致"
      [ -n "$PW" ] || die "密码为空"

      U="/Local/Default/Users/$SHORT"
      GUID=$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n' \
        | sed 's/^\(........\)\(....\)\(....\)\(....\)\(............\)$/\1-\2-\3-\4-\5/' | tr a-f A-F)
      FAILED=0
      d() { dscl -f "$NODE" localhost "$@" || { echo "   dscl $* 失败"; FAILED=1; }; }
      d -create "$U"
      d -create "$U" UserShell /bin/zsh
      d -create "$U" RealName "$FULL"
      d -create "$U" UniqueID 501
      d -create "$U" PrimaryGroupID 20
      d -create "$U" NFSHomeDirectory "/Users/$SHORT"
      d -create "$U" GeneratedUID "$GUID"
      d -passwd "$U" "$PW"
      d -append /Local/Default/Groups/admin GroupMembership "$SHORT"
      if [ "$FAILED" != 0 ]; then
        dscl -f "$NODE" localhost -delete "$U" >/dev/null 2>&1
        die "账号写入失败，已回滚"
      fi
      mkdir -p "$DATA/Users/$SHORT" && chown 501:20 "$DATA/Users/$SHORT" && chmod 755 "$DATA/Users/$SHORT" \
        || warn "家目录没建成，首次登录时系统会补"

      if [ "$AUTOLOGIN" = 1 ]; then
        key="125 137 82 35 210 188 221 234 163 185 31"
        bytes=$(printf '%s' "$PW" | od -An -tu1 | tr -s ' \n' ' ')
        n=$(echo $bytes | wc -w | tr -d ' ')
        pad=$(( 12 - (n % 12) ))
        i=0; out=""; set -- $key; k=("$@")
        for b in $bytes $(yes 0 | head -n "$pad"); do
          out="$out$(printf '\\%03o' $(( b ^ ${k[$((i % 11))]} )))"
          i=$((i + 1))
        done
        printf "$out" > "$DATA/private/etc/kcpassword" \
          && chmod 600 "$DATA/private/etc/kcpassword" && chown 0:0 "$DATA/private/etc/kcpassword" \
          && defaults write "$DATA/Library/Preferences/com.apple.loginwindow" autoLoginUser "$SHORT" \
          && printf '%s\n' "$SHORT" > "$DATA/private/var/db/.nullmoth-autologin" \
          && info "已设置自动登录（密码以可逆形式写入 kcpassword，装好驱动后请关闭）" \
          || warn "自动登录没设成；登录窗口若也是黑的，点屏幕中间盲输密码回车"
      fi
      touch "$DATA/private/var/db/.AppleSetupDone" || die "无法写入 .AppleSetupDone"
      info "账号已建: $SHORT（管理员，UID 501），设置阶段已标记完成"
    fi
  fi
fi

# ============================================================ 4. 驱动
BUILT=0
if [ "$DO_DRIVER" = 1 ]; then
  say "4. 安装 NullMoth 驱动"
  WORK="$DATA/Users/Shared/nm"
  mkdir -p "$WORK" || die "无法创建 $WORK"
  if [ ! -f "$WORK/pkgroot/install.sh" ]; then
    tar -xzf "$STICK/nm/nullmoth-nvidia-2.9.tar.gz" -C "$WORK" || die "解包失败（U 盘上的 tar 可能不完整）"
  fi
  PKG="$WORK/pkgroot"
  [ -d "$PKG/Library/Extensions" ] || die "$PKG 不完整"

  FW_SRC="$STICK/nm/nvfw"
  [ -d "$FW_SRC" ] || FW_SRC="$PKG/Users/Shared/nvfw"
  [ -d "$FW_SRC" ] || die "找不到 GSP 固件（U 盘 nm/nvfw 或 pkgroot/Users/Shared/nvfw）"

  EXT="$DATA/Library/Extensions"; GB="$DATA/Library/GPUBundles"
  FW="$DATA/Library/NullMoth/nvfw"
  mkdir -p "$EXT" "$GB" "$DATA/Library/NullMoth" || die "无法创建目标目录"

  for k in NVRM NVRMFB NVRMAGDC; do
    src="$PKG/Library/Extensions/$k.kext"
    [ -d "$src" ] || src="$PKG/Library/NullMoth/kexts/$MAJ/$k.kext"
    [ -d "$src" ] || die "包里缺少 $k.kext"
    rm -rf "$EXT/$k.kext"; ditto "$src" "$EXT/$k.kext" || die "复制 $k.kext 失败"
  done
  src="$PKG/Library/NullMoth/kexts/$MAJ/NVAccel.kext"
  [ -d "$src" ] || src="$PKG/Library/Extensions/NVAccel.kext"
  [ -d "$src" ] || die "缺少 NVAccel.kext"
  rm -rf "$EXT/NVAccel.kext"; ditto "$src" "$EXT/NVAccel.kext" || die "复制 NVAccel 失败"
  info "NVAccel: 使用 kexts/$MAJ"

  for b in NVMTLDriver.bundle nvmtl nvmtl-allow.txt; do
    [ -e "$PKG/Library/GPUBundles/$b" ] || { warn "包里没有 $b"; continue; }
    rm -rf "$GB/$b"; ditto "$PKG/Library/GPUBundles/$b" "$GB/$b" || die "复制 $b 失败"
  done
  [ -d "$PKG/Library/NullMoth/kexts" ] && ditto "$PKG/Library/NullMoth/kexts" "$DATA/Library/NullMoth/kexts"
  rm -rf "$FW"; mkdir -p "$FW"; ditto "$FW_SRC" "$FW" || die "复制固件失败"

  chown -R root:wheel "$EXT" "$GB" "$DATA/Library/NullMoth" 2>/dev/null
  chmod -R go-w,a+rX "$EXT/NVRM.kext" "$EXT/NVAccel.kext" "$EXT/NVRMFB.kext" "$EXT/NVRMAGDC.kext" 2>/dev/null
  chmod -R go-w,a+rX "$GB" 2>/dev/null
  [ -f "$GB/nvmtl-allow.txt" ] && chmod 644 "$GB/nvmtl-allow.txt"
  for d in "$GB/nvmtl/aircache" "$GB/nvmtl/spvcache"; do
    mkdir -p "$d" 2>/dev/null; chown -R _windowserver:wheel "$d" 2>/dev/null; chmod 755 "$d" 2>/dev/null
  done
  info "文件就位: kext $(ls -1 "$EXT" | grep -c kext) 个，固件 $(ls -1 "$FW"/*/* 2>/dev/null | wc -l | tr -d ' ') 个"

  if command -v kmutil >/dev/null; then
    say "4b. 给目标卷重建辅助内核集合"
    KC_DIR="$DATA/Library/KernelCollections"; AOUT="$KC_DIR/AuxiliaryKernelExtensions.kc"
    mkdir -p "$KC_DIR"; NEW="$AOUT.nm-new"; rm -f "$NEW"
    [ -f "$AOUT" ] && cp -p "$AOUT" "$AOUT.before-nullmoth" && info "已备份旧 AuxKC"
    KMLOG="$WORK/kmutil-create.log"; : > "$KMLOG"
    set -- create -n aux -z --allow-missing-kdk \
        --volume-root "$DATA" \
        --kernel "$SYSV/System/Library/Kernels/kernel" \
        -B "$SYSV/System/Library/KernelCollections/BootKernelExtensions.kc" \
        -S "$SYSV/System/Library/KernelCollections/SystemKernelExtensions.kc" \
        --repository "$EXT" -A "$NEW"
    info "kmutil $*"
    if kmutil "$@" >> "$KMLOG" 2>&1; then
      tail -10 "$KMLOG"
      if [ -f "$NEW" ] && kmutil inspect -a x86_64 -A "$NEW" 2>/dev/null | grep -q 'com.nullmoth.NVRM'; then
        n=$(kmutil inspect -a x86_64 -A "$NEW" 2>/dev/null | grep -c 'com.nullmoth\.')
        info "新集合里的 com.nullmoth.* : $n"
        if [ "$n" -ge 4 ]; then mv "$NEW" "$AOUT" && BUILT=1 && info "已写入 $AOUT（重启生效）"; else rm -f "$NEW"; fi
      else
        warn "新集合里没有 NVRM"; rm -f "$NEW"
      fi
    else
      warn "kmutil 构建失败（日志: $KMLOG）"; tail -10 "$KMLOG"; rm -f "$NEW"
    fi
  else
    warn "Recovery 里没有 kmutil，改用首启任务"
  fi

  if [ "$BUILT" = 0 ]; then
    say "4c. 首启任务（目标系统第一次启动时自己装）"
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
    cat > "$WORK/com.user.nminstall.plist" <<'EOP'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key><string>com.user.nminstall</string>
	<key>ProgramArguments</key>
	<array><string>/bin/bash</string><string>/Users/Shared/nm/run.sh</string></array>
	<key>RunAtLoad</key><true/>
	<key>StandardOutPath</key><string>/Users/Shared/nm/launchd.out</string>
	<key>StandardErrorPath</key><string>/Users/Shared/nm/launchd.err</string>
</dict>
</plist>
EOP
    mkdir -p "$DATA/Library/LaunchDaemons"
    cp "$WORK/com.user.nminstall.plist" "$DATA/Library/LaunchDaemons/"
    chown -R root:wheel "$WORK" "$DATA/Library/LaunchDaemons/com.user.nminstall.plist"
    chmod 755 "$WORK/run.sh"
    chmod 644 "$DATA/Library/LaunchDaemons/com.user.nminstall.plist"
    info "任务已写入（第一次启动 90 秒后自动装）"
  fi
fi

# ============================================================ 5. 汇总
say "5. 完成"
info "数据卷 : $DATA"
info "系统卷 : $SYSV"
info "账号   : $([ "$DO_ACCOUNT" = 1 ] && echo "${SHORT:-(已有/跳过)}" || echo 跳过)"
info "驱动   : $([ "$DO_DRIVER" = 0 ] && echo 跳过 || { [ "$BUILT" = 1 ] && echo '已写入 AuxKC（重启生效）' || echo '首启任务（90 秒后自动装）'; })"
cat <<EOF

接下来：
  1) ESP 用 EFI-Tahoe-83WW（Block 含 IONDRVSupport），boot-args 含 nvfb=1 nvaccel=1 nvfbheads=4。
  2) 重启选 macOS：
     - 驱动已写入 AuxKC → 第一次会慢，应直接看到登录/桌面（已设自动登录则跳过登录窗口）；
     - 首启任务 → 这次仍黑屏，等约 90 秒，再重启一次。
  3) 进桌面后：
       sudo rm -rf /Library/Extensions/NMXAudio.kext && sudo kmutil install --update-all
     关掉自动登录：系统设置 → 用户与群组 → 自动登录 → 关闭；并 sudo rm -f /private/etc/kcpassword
EOF
exit 0
