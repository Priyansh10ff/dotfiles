#!/usr/bin/env bash
# Mochi dashboard: one sample of system stats as key=value lines. No root needed.
# Never wakes the NVIDIA GPU: nvidia-smi only runs if it is already active.
read -r _ u n s i w x y z _ < /proc/stat
echo "cpu=$((u+n+s+x+y+z)) $((u+n+s+i+w+x+y+z))"
for h in /sys/class/hwmon/hwmon*; do
    [ "$(cat "$h/name" 2>/dev/null)" = coretemp ] && { echo "cputemp=$(cat "$h/temp1_input" 2>/dev/null)"; break; }
done
awk '/^cpu MHz/ {s+=$4; n++} END {if (n) printf "cpufreq=%d\n", s/n}' /proc/cpuinfo
# Intel iGPU (i915): current frequency and rc6 (idle) residency for a busy estimate
for c in /sys/class/drm/card*; do
    [ -e "$c/gt_act_freq_mhz" ] || continue
    grep -q "^DRIVER=i915\|^DRIVER=xe" "$c/device/uevent" 2>/dev/null || continue
    echo "igpufreq=$(cat "$c/gt_act_freq_mhz") $(cat "$c/gt_max_freq_mhz")"
    [ -r "$c/gt/gt0/rc6_residency_ms" ] && echo "igpurc6=$(cat "$c/gt/gt0/rc6_residency_ms")"
    break
done
echo "uptimems=$(awk '{printf "%d", $1*1000}' /proc/uptime)"
st="$(cat /sys/bus/pci/devices/0000:02:00.0/power/runtime_status 2>/dev/null || echo unknown)"
echo "nvstatus=$st"
if [ "$st" = active ] && command -v nvidia-smi >/dev/null; then
    echo "nvsmi=$(timeout 2 nvidia-smi --query-gpu=utilization.gpu,power.draw --format=csv,noheader,nounits 2>/dev/null | head -1)"
fi
awk '/^MemTotal/ {t=$2} /^MemAvailable/ {a=$2} /^SwapTotal/ {st=$2} /^SwapFree/ {sf=$2} END {printf "mem=%d %d\nswap=%d %d\n", t-a, t, st-sf, st}' /proc/meminfo
for b in /sys/class/power_supply/BAT*; do
    [ -d "$b" ] || continue
    echo "bat=$(cat "$b/capacity" 2>/dev/null) $(cat "$b/status" 2>/dev/null | tr ' ' _) $(cat "$b/power_now" 2>/dev/null || echo 0) $(cat "$b/energy_now" 2>/dev/null || echo 0) $(cat "$b/energy_full" 2>/dev/null || echo 0) $(cat "$b/charge_control_end_threshold" 2>/dev/null || echo -)"
    break
done
df -B1 --output=used,size / | awk 'NR==2 {print "disk=" $1 " " $2}'
grep -q zram /proc/swaps && echo "swapkind=zram"
awk 'NR>2 {sub(/^ +/, ""); split($0, a, /:/); if (a[1] == "lo") next; split(a[2], f, / +/); n = (f[1] == "" ? 1 : 0); rx += f[1+n]; tx += f[9+n]} END {printf "net=%d %d\n", rx, tx}' /proc/net/dev
echo "profile=$(powerprofilesctl get 2>/dev/null)"
for h in /sys/class/hwmon/hwmon*; do
    [ "$(cat "$h/name" 2>/dev/null)" = asus ] && { echo "fan=$(cat "$h/fan1_input" 2>/dev/null)"; break; }
done
command -v asusctl >/dev/null && echo "asus=$(timeout 1 asusctl profile get 2>/dev/null | sed -n 's/^Active profile: //p' | tr 'A-Z' 'a-z')"
