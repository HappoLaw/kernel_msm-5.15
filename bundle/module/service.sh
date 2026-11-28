#!/system/bin/sh
# One-shot, no loop. Optional override in /data/adb/force120vk.conf: IO_SCHED=, GOV=
[ -f /data/adb/force120vk.conf ] && . /data/adb/force120vk.conf
IO_SCHED=${IO_SCHED:-mq-deadline}
GOV=${GOV:-vorpal}
S="cmd settings"
w() { [ -w "$1" ] && echo "$2" > "$1"; }

while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 2; done
sleep 10

# One-time: undo the blur switch older versions of this module set
if [ ! -f /data/adb/force120vk.unblur ]; then
  $S delete global disable_window_blurs
  : > /data/adb/force120vk.unblur
fi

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

# One-time GPU report so a GPU governor/tunable can be chosen for this exact driver
if [ ! -f /data/adb/force120vk.gpudiag ]; then
  {
    G=/sys/class/kgsl/kgsl-3d0
    echo "== devfreq"; ls $G/devfreq 2>&1
    echo "== governors"; cat $G/devfreq/available_governors 2>&1; cat $G/devfreq/governor 2>&1
    echo "== freqs"; cat $G/devfreq/available_frequencies $G/devfreq/cur_freq $G/gpu_available_frequencies 2>&1
    echo "== kgsl nodes"; ls $G 2>&1
    echo "== adreno_tz params"; ls /sys/module/msm_adreno_tz/parameters 2>&1
    echo "== gpu_busy"; cat $G/gpubusy $G/idle_timer $G/thermal_pwrlevel 2>&1
  } > /sdcard/gpu_diag.txt 2>&1
  : > /data/adb/force120vk.gpudiag
fi

# SystemUI + launcher priority (now, and again after the ROM settles)
sh "${0%/*}/prio.sh"

stop_loggers() {
  for svc in logd logcatd statsd traced traced_probes incidentd cnss_diag vendor.cnss_diag diag_mdlog tcpdump; do
    [ "$(getprop init.svc.$svc)" = "running" ] && stop "$svc" >/dev/null 2>&1
  done
}
stop_loggers; sleep 90; stop_loggers; sh "${0%/*}/prio.sh"
exit 0
