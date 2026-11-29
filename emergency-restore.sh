#!/system/bin/sh
# shellcheck shell=sh
D=/data/adb/powerbalance
umask 077
mkdir -p "$D" || exit 1
chmod 700 "$D"
get() { if [ -f "$D/$1" ]; then cat "$D/$1"; else printf '%s\n' "$2"; fi; }
put() { printf '%s\n' "$2" > "$D/$1.tmp.$$" && mv -f "$D/$1.tmp.$$" "$D/$1"; }
log() { [ ! -f "$D/log" ] || [ "$(wc -c < "$D/log")" -lt 65536 ] || mv -f "$D/log" "$D/log.old"; printf '%s %s\n' "$(date '+%m-%d %H:%M:%S')" "$*" >> "$D/log"; }
validpkg() { printf '%s\n' "$1" | grep -Eq '^[A-Za-z0-9_]+(\.[A-Za-z0-9_]+)+$'; }
# serialize changes, including daemon restoration and user actions
lock() {
  n=0
  while ! mkdir "$D/lock" 2>/dev/null; do
    owner=$(cat "$D/lock/pid" 2>/dev/null)
    oldboot=$(cat "$D/lock/boot" 2>/dev/null); thisboot=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)
    if [ -n "$oldboot" ] && [ "$oldboot" != "$thisboot" ]; then rm -f "$D/lock/pid" "$D/lock/boot"; rmdir "$D/lock" 2>/dev/null; continue; fi
    case "$owner" in ''|*[!0-9]*) ;; *) if ! kill -0 "$owner" 2>/dev/null; then rm -f "$D/lock/pid" "$D/lock/boot"; rmdir "$D/lock" 2>/dev/null; fi;; esac
    n=$((n+1)); [ "$n" -lt 20 ] || return 1; sleep 1
  done
  printf '%s\n' "$$" > "$D/lock/pid"
  cat /proc/sys/kernel/random/boot_id > "$D/lock/boot" 2>/dev/null
}
unlock() { rm -f "$D/lock/pid" "$D/lock/boot"; rmdir "$D/lock" 2>/dev/null; }
bucket() { am get-standby-bucket --user 0 "$1" 2>/dev/null | tr -d '\r' | tail -n 1 | tr -d ' '; }
validbucket() { case "$1" in 10|20|30|40|45|50) return 0;; *) return 1;; esac; }
# Restore only our change, not a newer change by Android or another tool.
restore() {
  [ -s "$D/journal" ] || return 0
  : > "$D/retry.$$"
  while read -r p old target; do
    validpkg "$p" && validbucket "$old" && validbucket "$target" || continue
    current=$(bucket "$p")
    if [ "$current" = "$target" ]; then
      if am set-standby-bucket --user 0 "$p" "$old" >/dev/null 2>&1 && [ "$(bucket "$p")" = "$old" ]; then log "RESTORE $p $old"; else printf '%s %s %s\n' "$p" "$old" "$target" >> "$D/retry.$$"; fi
    elif validbucket "$current"; then log "RESTORE skip $p (system changed bucket)"
    else printf '%s %s %s\n' "$p" "$old" "$target" >> "$D/retry.$$"; fi
  done < "$D/journal"
  mv -f "$D/retry.$$" "$D/journal"
  [ ! -s "$D/journal" ]
}
# Only explicit, third-party launcher apps with an unshared UID and no active process.
# If a prerequisite cannot be inspected, skip all writes.
apply() {
  third=$(pm list packages -3 -U --user 0 2>/dev/null) || return
  all=$(pm list packages -U --user 0 2>/dev/null) || return
  launch=$(cmd package query-activities --brief --components --user 0 -a android.intent.action.MAIN -c android.intent.category.LAUNCHER 2>/dev/null) || return
  procs=$(ps -A -o UID 2>/dev/null) || return
  printf '%s\n' "$procs" | grep -q '^[[:space:]]*[0-9]' || return
  # Refuse non-primary user, active audio, call or VPN uncertainty by excluding running UIDs.
  [ "$(am get-current-user 2>/dev/null)" = 0 ] || return
  mode=$(get mode 2)
  for p in $(printf '%s\n' "$(get apps '') $(get freezeapps '')" | tr ' ' '\n' | sort -u); do
    validpkg "$p" || continue
    case "$p" in com.android.*|com.google.android.*|android|*launcher*|*keyboard*|*inputmethod*|*vpn*|*kernelsu*|*magisk*|*apatch*) continue;; esac
    for f in whitelist games; do get "$f" '' | tr ' ' '\n' | grep -Fxq "$p" && continue 2; done
    printf '%s\n' "$launch" | grep -Fq "$p/" || continue
    line=$(printf '%s\n' "$third" | awk -v p="package:$p" '$1==p {print $2; exit}')
    uid=${line#uid:}; case "$uid" in ''|*[!0-9]*) continue;; esac
    [ "$uid" -ge 10000 ] || continue
    [ "$(printf '%s\n' "$all" | awk -v u="uid:$uid" '$2==u{n++}END{print n+0}')" = 1 ] || continue
    # Check running UID again directly before each write.
    procs=$(ps -A -o UID 2>/dev/null) || return
    printf '%s\n' "$procs" | grep -q '^[[:space:]]*[0-9]' || return
    printf '%s\n' "$procs" | awk -v u="$uid" '$1==u{f=1}END{exit !f}' && continue
    [ "$(get enabled 1)" = 1 ] && safe_screen || return
    [ ! -f "$D/journal" ] || ! awk -v p="$p" '$1==p{f=1}END{exit !f}' "$D/journal" || continue
    target=0
    if [ "$(get background 1)" = 1 ] && get apps '' | tr ' ' '\n' | grep -Fxq "$p"; then case "$mode" in 1|2) target=30;; 3|4) target=40;; esac; fi
    if [ "$(get freeze 0)" = 1 ] && get freezeapps '' | tr ' ' '\n' | grep -Fxq "$p"; then target=45; fi
    [ "$target" -gt 0 ] || continue
    old=$(bucket "$p"); validbucket "$old" || continue
    [ "$old" -lt "$target" ] || continue
    printf '%s %s %s\n' "$p" "$old" "$target" >> "$D/journal" || return
    if am set-standby-bucket --user 0 "$p" "$target" >/dev/null 2>&1 && [ "$(bucket "$p")" = "$target" ]; then log "APPLY $p $old -> $target"; else log "WARN unsupported/failed: $p"; fi
  done
}
safe_screen() {
  power=$(dumpsys power 2>/dev/null) || return 1
  printf '%s\n' "$power" | grep -Eq 'mWakefulness=Asleep([[:space:]]|$)' || return 1
  printf '%s\n' "$power" | grep -Eq 'mIsPowered=false([[:space:]]|$)' || return 1
  # Any wake lock, active display or uncertain format: conservative skip.
  printf '%s\n' "$power" | grep -Eq 'mWakeLockSummary=0x0([[:space:]]|$)' || return 1
  [ "$(am get-current-user 2>/dev/null)" = 0 ]
}
lock || { echo 'Busy: retry after a few seconds'; exit 1; }
trap 'unlock' EXIT
put enabled 0
if restore; then echo 'Restored all outstanding records'; else echo 'Some records remain; retry after Android finishes booting'; exit 1; fi
