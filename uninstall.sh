#!/system/bin/sh
# Keep journal on failure for emergency restoration.
/system/bin/sh "${0%/*}/scripts/control.sh" stop && rm -rf /data/adb/powerbalance
