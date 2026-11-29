#!/system/bin/sh
P=${0%/*}; . "$P/common.sh"
start() { [ ! -e "$P/../disable" ] && [ ! -e "$P/../remove" ] || return 1; /system/bin/sh "$P/daemon.sh" </dev/null >/dev/null 2>&1 & }
stop() { put enabled 0; restore; result=$?; put state stopped; log "STOP restore_result=$result"; return "$result"; }
status() { for k in enabled mode idle background freeze monitor delay autostart debug apps freezeapps whitelist games state; do case "$k" in enabled|idle|background|monitor|autostart) def=1;; mode) def=2;; delay) def=15;; freeze|debug) def=0;; state) def=stopped;; *) def='';; esac; printf '%s=%s\n' "$k" "$(get "$k" "$def")"; done; printf 'pending=%s\n' "$(if [ -f "$D/journal" ]; then wc -l < "$D/journal"; else echo 0; fi)"; }
case "$1" in
 status) status; exit;;
 apps) pm list packages -3 --user 0 | sed 's/^package://' | sort; exit;;
 logs) tail -n 150 "$D/log" 2>/dev/null; echo '--- 最近电源状态采样 ---'; cat "$D/power_sample" 2>/dev/null; exit 0;;
 device)
  for k in ro.product.brand ro.product.model ro.product.device ro.soc.model ro.soc.manufacturer ro.build.version.release ro.product.cpu.abi ro.build.display.id ro.mi.os.version.name ro.miui.ui.version.name ro.build.version.oplusrom ro.vivo.os.version ro.build.version.emui ro.build.version.oneui; do printf '%s=%s\n' "$k" "$(getprop "$k")"; done
  printf 'kernel=%s\nroot=%s\nram=%s\nselinux=%s\n' "$(uname -r)" "$(get root unknown)" "$(awk '/MemTotal/{print $2 " kB"}' /proc/meminfo)" "$(getenforce 2>/dev/null)"; exit;;
 battery) /system/bin/sh "$P/battery.sh"; exit;;
esac
lock || { echo 'busy'; exit 1; }
trap 'unlock' EXIT
case "$1" in
 boot) if ! restore; then put enabled 0; log 'WARN boot recovery pending'; exit 1; fi; if [ "$(get enabled 1)" = 1 ] && [ "$(get autostart 1)" = 1 ]; then start; else put enabled 0; put state stopped; fi;;
 start) restore || exit 1; put enabled 1; start;;
 stop) stop || exit 1;;
 toggle) if [ "$(get enabled 1)" = 1 ]; then stop || exit 1; else restore || exit 1; put enabled 1; start; fi;;
 mode) case "$2" in 1|2|3|4) restore || exit 1; put mode "$2"; put idle 1; put monitor 1; case "$2" in 1) put delay 30;; 2) put delay 15;; 3) put delay 10;; 4) put delay 5;; esac; [ "$2" = 1 ] && put background 0 || put background 1; log "MODE $2";; *) exit 2;; esac;;
 set) case "$2:$3" in idle:[01]|background:[01]|freeze:[01]|monitor:[01]|autostart:[01]|debug:[01]|delay:5|delay:10|delay:15|delay:30) ;; *) exit 2;; esac; restore || exit 1; put "$2" "$3";;
 list) case "$2" in apps|freezeapps|whitelist|games) ;; *) exit 2;; esac; shift; key=$1; shift; [ "$#" -le 100 ] || exit 2; for p in "$@"; do validpkg "$p" || exit 2; done; restore || exit 1; put "$key" "$*";;
 clearlog) rm -f "$D/log" "$D/log.old" "$D/power_sample";;
 reset) restore || exit 1; for k in mode idle background freeze monitor delay autostart debug apps freezeapps whitelist games; do rm -f "$D/$k"; done;;
 *) exit 2;;
esac
status
