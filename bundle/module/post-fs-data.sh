#!/system/bin/sh
# Blur off, set before SurfaceFlinger/SystemUI start (Bye-Blur v3 list + AOSP/ColorOS keys)
for p in ro.launcher.blur.appLaunch ro.surface_flinger.supports_background_blur ro.sf.blurs_are_expensive \
         enable_blurs_on_windows ro.sf.blurs_are_caro ro.miui.has_real_blur; do
  resetprop -n $p 0
done
for p in persist.sys.sf.disable_blurs persist.sysui.disableBlur disableBlurs; do
  resetprop -n $p true
done
resetprop -n ro.sf.blurs_are_caro 1
resetprop -n persist.sys.background_blur_supported false
resetprop -n persist.sys.background_blur_status_default false
resetprop -n persist.sys.background_blur_setting_enable false
# UBWC stays on; loggers quieter
resetprop -n debug.gralloc.gfx_ubwc_disable 0
resetprop -n debug.mdpcomp.logs 0
resetprop -n persist.log.tag S
resetprop -n persist.traced.enable 0
exit 0
