#!/system/bin/sh
# One-shot: runs once when boot completes, applies settings, exits. No loops, no sleeps.
[ -f /data/adb/force120vk.conf ] && . /data/adb/force120vk.conf
IO_SCHED=${IO_SCHED:-mq-deadline}
GOV=${GOV:-vorpal}
S="cmd settings"
w() { [ -w "$1" ] && echo "$2" > "$1"; }

# block until boot completes (kernel wait, no polling)
resetprop -w sys.boot_completed 1 2>/dev/null || while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 2; done

# zram: 2GB (only if the kernel has zram); keep the current compressor
Z=/sys/block/zram0
if [ -d "$Z" ] && [ "$(cat $Z/disksize)" != 2147483648 ]; then
  ALGO=$(sed -n 's/.*\[\(.*\)\].*/\1/p' $Z/comp_algorithm)
  swapoff /dev/block/zram0 >/dev/null 2>&1
  echo 1 > $Z/reset
  [ -n "$ALGO" ] && echo "$ALGO" > $Z/comp_algorithm 2>/dev/null
  echo 2147483648 > $Z/disksize
  mkswap /dev/block/zram0 >/dev/null 2>&1
  swapon /dev/block/zram0 >/dev/null 2>&1
fi

# governor: vorpal (no frequency pinning)
for p in /sys/devices/system/cpu/cpufreq/policy*; do
  w "$p/scaling_governor" "$GOV"
done

# foreground app: latency-sensitive placement
w /dev/cpuctl/top-app/cpu.uclamp.latency_sensitive 1

# stop background child-process killing
$S put global settings_enable_monitor_phantom_procs false
cmd device_config put activity_manager max_phantom_processes 2147483647 >/dev/null 2>&1

# I/O
for b in /sys/block/sd[a-z] /sys/block/mmcblk[0-9]; do
  [ -d "$b/queue" ] || continue
  grep -q "$IO_SCHED" $b/queue/scheduler 2>/dev/null && w $b/queue/scheduler "$IO_SCHED"
  w $b/queue/iostats 0
  w $b/queue/add_random 0
done

# SystemUI + launcher priority
sh "${0%/*}/prio.sh"

# loggers off
for svc in logd logcatd statsd traced traced_probes incidentd cnss_diag vendor.cnss_diag diag_mdlog tcpdump; do
  [ "$(getprop init.svc.$svc)" = "running" ] && stop "$svc" >/dev/null 2>&1
done
exit 0
