#!/bin/bash
# Read-only macOS snapshot. No mounting, sudo, uploads or persistent changes.
set -u
export PATH=/usr/bin:/bin:/usr/sbin:/sbin LC_ALL=C
if [ "$(uname -s)" != Darwin ]; then
  echo "Run this on the target Mac." >&2
  exit 2
fi
printf 'macOS %s (%s) / Darwin %s\n' "$(sw_vers -productVersion)" "$(sw_vers -buildVersion)" "$(uname -r)"
printf 'CPU: %s / physical: %s / logical: %s\n' "$(sysctl -n machdep.cpu.brand_string)" "$(sysctl -n hw.physicalcpu)" "$(sysctl -n hw.logicalcpu)"
printf 'CPU active: %s / physical max: %s / machdep.cpu.core_count: %s\n' "$(sysctl -n hw.activecpu)" "$(sysctl -n hw.physicalcpu_max)" "$(sysctl -n machdep.cpu.core_count)"
printf '\n[Current boot ACPI table lengths in hex]\n'
/usr/bin/log show --last boot --style compact --predicate 'process == "kernel" AND senderImagePath CONTAINS "AppleACPIPlatform"' 2>/dev/null |
  awk '/APIC 0x|DSDT 0x/ {
    for (i=1; i<=NF-2; i++) {
      if (($i=="APIC" || $i=="DSDT") && $(i+1) ~ /^0x/ && $(i+2) ~ /^[0-9A-Fa-f]+$/ && !seen[$(i+1)]++) {
        print $i, $(i+2)
        if ($i=="APIC") count++
      }
    }
  }
  END {
    if (!count) print "APIC records unavailable"
    if (count>1) print "Multiple APIC tables: review ACPI Add and Delete together"
  }'
printf '\n[Boot flags, selected only]\n'
sysctl -n kern.bootargs 2>/dev/null | tr ' ' '\n' | grep -E '^((gfxrst|nv(fb|accel|fbheads|rmacpibl|rmtgp|rmgps|rmnvpcf)|alcid|alcverbs|amfi|amfi_get_out_of_my_way|ipc_control_port_options|TSC_sync_margin)=(0x)?[0-9a-fA-F]{1,8}|keepsyms=1|-(itlawdl|vgpio-mtp-allow-irq|lnlusb4_off|btlfxa2dpcheck|ibtcompatbeta|nvkmsnosmooth))$' || echo 'No matching flags reported'
csrutil status 2>/dev/null | head -1
printf '\n[Loaded drivers, selected only]\n'
if loaded=$(kmutil showloaded 2>/dev/null); then
  printf '%s\n' "$loaded" | awk 'tolower($6) ~ /\.(lilu|virtualsmc|cpurebuild|cputopologyrebuild|cputscsync|legioncpupower|airportitlwm|intelbluetoothfirmware|intelbtpatcher|bluetoolfixup|appleigc|applealc|aw88399driver|voodooi2c|voodooi2chid|voodoogpio|usbtoolbox|utbmap|lnlusb4|nmtrust|nvaccel|nvrm|nvrmfb|nmxaudio)$/ {print $6, $7; n++} END {if (!n) print "No matches or unknown output format"}'
else
  echo 'kmutil unavailable'
fi
printf '\n[Graphics]\n'
system_profiler SPDisplaysDataType 2>/dev/null | grep -Ei '(Chipset Model|Metal Support|Metal Family|VRAM[^:]*|Resolution):' || echo 'Display details unavailable'
printf '\n[Power and sleep]\n'
pmset -g batt | grep -Eo 'AC Power|Battery Power|[0-9]+%|discharging|charging|charged'
pmset -g custom | awk '/^(Battery Power|AC Power)/ || $1 ~ /^(sleep|displaysleep|hibernatemode|standby|powernap|lowpowermode|womp|tcpkeepalive)$/'
pmset -g assertions | awk '$1 ~ /^(PreventSystemSleep|PreventUserIdleSystemSleep|PreventUserIdleDisplaySleep|ExternalMedia)$/ && $2 ~ /^[01]$/ {print $1,$2}
  $1 == "pid" && / (PreventUserIdleSystemSleep|PreventSystemSleep) named:/ {
    name=$2; sub(/^[0-9]+\(/,"",name); sub(/\):$/,"",name)
    if (name ~ /^[A-Za-z0-9_.-]+$/) print "Sleep assertion owner:",name
  }'
printf '\n[USB port nodes, not physical connector counts]\n'
ioreg -p IOService -r -c AppleUSBHostPort -w0 2>/dev/null | awk '/[+]-o (HS|SS|USR|UK|PRT)[0-9]+@/ {s=$0;sub(/^.*[+]-o /,"",s);split(s,a," ");if(a[1] ~ /^(HS|SS|USR|UK|PRT)[0-9]+@[0-9a-fA-F]+$/){print a[1];n++}} END {if(!n)print "No named USB ports visible"}'
