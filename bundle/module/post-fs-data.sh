#!/system/bin/sh
# UBWC stays on (less DDR traffic); loggers quieter
resetprop -n debug.gralloc.gfx_ubwc_disable 0
resetprop -n debug.mdpcomp.logs 0
resetprop -n persist.log.tag S
resetprop -n persist.traced.enable 0
exit 0
