#!/system/bin/sh
# Read-only battery telemetry. Linux power_supply ABI: uA, uAh, uV.
B=/sys/class/power_supply/battery
O=/sys/class/oplus_chg/battery
emit() { v=$(cat "$2" 2>/dev/null) || return; printf '%s\n' "$v" | grep -Eq '^-?[0-9]{1,12}$' || return; printf '%s=%s\n' "$1" "$v"; }
dumpsys battery 2>/dev/null | awk -F: '/^[[:space:]]*(level|temperature|voltage|status|health|present):/{gsub(/^[[:space:]]+|[[:space:]]+$/, "", $1);gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2);if($2 ~ /^[0-9]+$/ || $2 == "true" || $2 == "false") print $1 "=" $2}'
for k in current_now current_avg voltage_now charge_full charge_full_design charge_counter cycle_count; do emit "$k" "$B/$k"; done
for k in battery_fcc battery_soh battery_rm batt_qmax vbat_uv; do emit "$k" "$O/$k"; done
# No serial number collection, no writes, no arbitrary user paths.
exit 0
