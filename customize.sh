ui_print "- PowerBalance 2.3.0 / 亦风信子QwQ"
[ "${API:-0}" -ge 29 ] || abort "Android 10+ required"
if [ -f /data/adb/powerbalance/journal ] && [ -s /data/adb/powerbalance/journal ]; then
  OLD=/data/adb/modules/powerbalance/scripts/control.sh
  [ -f "$OLD" ] && /system/bin/sh "$OLD" stop || abort "Please turn off old PowerBalance and restore before update"
fi
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/action.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755
set_perm_recursive "$MODPATH/scripts" 0 0 0755 0755
mkdir -p /data/adb/powerbalance
chmod 700 /data/adb/powerbalance
if [ "$KSU" = true ]; then ROOT=KernelSU; elif [ "$APATCH" = true ]; then ROOT=APatch; else ROOT=Magisk; fi
printf '%s\n' "$ROOT" > /data/adb/powerbalance/root
ui_print "- Reboot, then configure apps in WebUI. No CPU/GPU changes."
