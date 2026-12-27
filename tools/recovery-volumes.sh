# Shared by both Recovery installers. Requires macOS plutil and diskutil.
plist_value() {
  printf '%s' "$1" | plutil -extract "$2" raw -o - - 2>/dev/null
}

# Select by device identifier, never by volume name or enumeration order.
requested_device() {
  local details mountpoint
  case "$1" in /Volumes/*) ;; *) return 1;; esac
  details=$(diskutil info -plist "$1") || return 1
  mountpoint=$(plist_value "$details" MountPoint) || return 1
  [ "$mountpoint" = "${1%/}" ] || return 1
  plist_value "$details" DeviceIdentifier
}

target_mount() {
  local details mp
  details=$(diskutil info -plist "$1") || return 1
  mp=$(plist_value "$details" MountPoint) || mp=""
  if [ -z "$mp" ]; then
    diskutil mount "$1" >/dev/null || return 1
    details=$(diskutil info -plist "$1") || return 1
    mp=$(plist_value "$details" MountPoint) || return 1
  fi
  case "$mp" in /Volumes/*) ;; *) return 1;; esac
  [ "$(plist_value "$details" APFSVolumeGroupID)" = "$2" ] || return 1
  [ "$(requested_device "$mp")" = "$1" ] || return 1
  printf '%s\n' "$mp"
}

select_targets() {
  local tree c=0 g i key group role dev data system want_data="" want_sys=""
  local chosen="" data_dev="" sys_dev=""
  if [ -n "$DATA" ]; then
    want_data=$(requested_device "$DATA") || die "请指定已挂载的数据卷根目录"
  fi
  if [ -n "$SYSV" ]; then
    want_sys=$(requested_device "$SYSV") || die "请指定已挂载的系统卷根目录"
  fi
  tree=$(diskutil apfs listVolumeGroups -plist) || die "读取 APFS 卷组失败"
  while plist_value "$tree" "Containers.$c.ContainerReference" >/dev/null; do
    g=0
    while :; do
      key="Containers.$c.VolumeGroups.$g"
      group=$(plist_value "$tree" "$key.APFSVolumeGroupUUID") || break
      g=$((g+1))
      i=0; data=""; system=""
      while dev=$(plist_value "$tree" "$key.Volumes.$i.DeviceIdentifier"); do
        role=$(plist_value "$tree" "$key.Volumes.$i.Role") || die "无法识别卷角色"
        case "$role" in
          Data) [ -z "$data" ] || die "卷组中有多个数据卷"; data=$dev;;
          System) [ -z "$system" ] || die "卷组中有多个系统卷"; system=$dev;;
        esac
        i=$((i+1))
      done
      [ -n "$group" ] && [ -n "$data" ] && [ -n "$system" ] || continue
      [ -z "$want_data" ] || [ "$data" = "$want_data" ] || continue
      [ -z "$want_sys" ] || [ "$system" = "$want_sys" ] || continue
      [ -z "$chosen" ] || die "有多个 macOS 卷组，请用 --data 或 --system 指定目标"
      chosen=$group; data_dev=$data; sys_dev=$system
    done
    c=$((c+1))
  done
  [ -n "$chosen" ] || die "未找到同一 APFS 卷组的 Data 和 System，请检查路径与角色"
  DATA=$(target_mount "$data_dev" "$chosen") || die "请在磁盘工具中解锁并挂载目标数据卷"
  SYSV=$(target_mount "$sys_dev" "$chosen") || die "无法确认目标系统卷，请检查挂载点"
  [ -d "$DATA/private/var/db" ] && [ -w "$DATA" ] || die "目标数据卷无效或不可写"
  [ -f "$SYSV/System/Library/KernelCollections/BootKernelExtensions.kc" ] || die "目标系统卷缺少 BootKernelExtensions.kc"
  info "数据卷: $DATA"
  info "系统卷: $SYSV"
}
