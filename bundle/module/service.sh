#!/system/bin/sh
# One-shot, no loop. Optional override in /data/adb/force120vk.conf: IO_SCHED=, GOV=
[ -f /data/adb/force120vk.conf ] && . /data/adb/force120vk.conf
IO_SCHED=${IO_SCHED:-mq-deadline}
GOV=${GOV:-vorpal}
S="cmd settings"
w() { [ -w "$1" ] && echo "$2" > "$1"; }

while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 2; done
sleep 10

# Blur off: framework-level switch (works for AOSP-style windows/backdrops)
$S put global disable_window_blurs 1

# CPU governor: use vorpal (touch boost) when the kernel has it, else leave the default alone.
# No frequency pinning: min/max untouched.
for p in /sys/devices/system/cpu/cpufreq/policy*; do
  grep -qw "$GOV" "$p/scaling_available_governors" 2>/dev/null && w "$p/scaling_governor" "$GOV"
done

# Foreground app gets scheduling priority: latency-sensitive placement for top-app (no freq pinning)
for g in top-app; do
  w /dev/cpuctl/$g/cpu.uclamp.latency_sensitive 1
done

# Multitasking: stop Android 12+ from killing background child processes
$S put global settings_enable_monitor_phantom_procs false
cmd device_config put activity_manager max_phantom_processes 2147483647 >/dev/null 2>&1

# I/O
for b in /sys/block/sd[a-z] /sys/block/mmcblk[0-9]; do
  [ -d "$b/queue" ] || continue
  grep -q "$IO_SCHED" $b/queue/scheduler 2>/dev/null && w $b/queue/scheduler "$IO_SCHED"
  w $b/queue/iostats 0
  w $b/queue/add_random 0
done

# One-time diagnostics so the remaining ColorOS blur can be tracked down
if [ ! -f /data/adb/force120vk.diag ]; then
  {
    echo "== blur props"; getprop | grep -i blur
    echo "== settings (global/system/secure) blur"
    for n in global system secure; do $S list $n | grep -i blur; done
    echo "== overlays"; cmd overlay list 2>/dev/null | grep -i -E "blur|oplus|coloros" | head -60
    echo "== governors"; cat /sys/devices/system/cpu/cpufreq/policy0/scaling_available_governors
    echo "== current"; cat /sys/devices/system/cpu/cpufreq/policy*/scaling_governor
  } > /sdcard/blur_diag.txt 2>&1
  : > /data/adb/force120vk.diag
fi

stop_loggers() {
  for svc in logd logcatd statsd traced traced_probes incidentd cnss_diag vendor.cnss_diag diag_mdlog tcpdump; do
    [ "$(getprop init.svc.$svc)" = "running" ] && stop "$svc" >/dev/null 2>&1
  done
}
stop_loggers; sleep 90; stop_loggers
exit 0
