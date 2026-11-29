#!/system/bin/sh
P=${0%/*}; . "$P/common.sh"
lock || exit 1
oldpid=$(get pid '')
case "$oldpid" in ''|*[!0-9]*) ;; *) if kill -0 "$oldpid" 2>/dev/null && tr '\000' ' ' < /proc/"$oldpid"/cmdline 2>/dev/null | grep -Fq "$P/daemon.sh"; then unlock; exit 0; fi;; esac
put pid "$$"; unlock
trap 'exit 0' INT TERM
trap 'if lock; then restore; [ "$(get pid "")" != "$$" ] || rm -f "$D/pid"; put state stopped; unlock; fi' EXIT
log 'START monitor'
since=0; lastdiag=0; evaluated=0
while [ "$(get enabled 1)" = 1 ] && [ ! -e "$P/../disable" ] && [ ! -e "$P/../remove" ]; do
  lock || { sleep 5; continue; }
  if [ "$(get enabled 1)" != 1 ]; then unlock; break; fi
  now=$(cut -d. -f1 /proc/uptime)
  waittime=30
  if ! safe_screen; then
    since=0; evaluated=0; restore || log 'WARN restore pending'; put state protected
  else
    [ "$since" -ne 0 ] || since=$now
    mins=$(get delay 15)
    if [ "$((now-since))" -ge "$((mins*60))" ] && [ "$(get idle 1)" = 1 ]; then
      if [ "$evaluated" = 0 ]; then apply; evaluated=1; fi; put state standby
    else put state waiting; fi
  fi
  if [ -s "$D/journal" ]; then waittime=8; fi
  if [ "$(get monitor 1)" = 1 ] && [ "$((now-lastdiag))" -ge 900 ]; then
    lastdiag=$now
    # read-only sample, not a diagnosis of which app caused battery drain
    dumpsys power 2>/dev/null | grep -E 'mWakefulness=|mWakeLockSummary=|mIsPowered=' | head -n 8 > "$D/power_sample"
    [ "$(get debug 0)" != 1 ] || log 'DEBUG power sample updated'
  fi
  unlock
  sleep "$waittime"
done
