#!/system/bin/sh
# Give SystemUI and the home launcher top scheduling priority (touch / gesture latency).
# Raises every thread's priority and keeps them in the top-app cgroup. No frequency pinning.
NICE=${NICE:--15}
[ -f /data/adb/force120vk.conf ] && . /data/adb/force120vk.conf

LAUNCHER=$(cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null | tail -1 | cut -d/ -f1)
for pkg in com.android.systemui "$LAUNCHER"; do
  [ -n "$pkg" ] || continue
  for pid in $(pidof "$pkg"); do
    for t in /proc/$pid/task/*; do
      tid=${t##*/}
      renice -n "$NICE" -p "$tid" >/dev/null 2>&1
      [ -w /dev/cpuctl/top-app/tasks ] && echo "$tid" > /dev/cpuctl/top-app/tasks 2>/dev/null
    done
  done
done
exit 0
