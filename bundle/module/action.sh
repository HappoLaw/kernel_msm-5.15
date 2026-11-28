#!/system/bin/sh
# Action button: re-apply SystemUI/launcher priority (use after the launcher restarts)
sh "${0%/*}/prio.sh"
echo "SystemUI + launcher priority re-applied"
