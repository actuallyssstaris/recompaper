# NickelMenu normally passes these on. Work them out if it didn't.
[ -z "$PRODUCT" ] && [ -x /bin/kobo_config.sh ] && PRODUCT=$(/bin/kobo_config.sh 2>/dev/null)
[ -z "$PLATFORM" ] && PLATFORM=$(dd if=/dev/mmcblk0 bs=512 skip=1024 count=1 2>/dev/null | grep -o '[a-z0-9-]*' | head -n 1)
export PRODUCT PLATFORM
log "product=$PRODUCT platform=$PLATFORM"
#!/bin/sh
# Starts Emerald from NickelMenu. Nickel is stopped while you play and started
# again when you quit. Don't run this over ssh: Nickel needs the environment
# NickelMenu gives it.
PATH="/sbin:/bin:/usr/sbin:/usr/bin:/usr/lib"
DIR=$(cd "$(dirname "$0")" && pwd)
LOG="$DIR/emerald.log"
ROM="$DIR/emerald.gba"
[ -f "$ROM" ] || ROM=$(ls "$DIR"/*.gba 2>/dev/null | head -n 1)

log() { echo "$(date '+%F %T') $*" >>"$LOG"; }
[ -f "$LOG" ] && [ "$(wc -c <"$LOG")" -gt 524288 ] && mv -f "$LOG" "$LOG.1"
log "=== start"

# NickelMenu normally passes these on. Work them out if it didn't.
[ -z "$PRODUCT" ] && [ -x /bin/kobo_config.sh ] && PRODUCT=$(/bin/kobo_config.sh 2>/dev/null)
export PRODUCT PLATFORM
log "product=$PRODUCT platform=$PLATFORM"
if [ ! -f "$ROM" ]; then
    log "no ROM: put your Pokemon Emerald (USA) dump at $DIR/emerald.gba"
    exit 1
fi

# --- stop Nickel ---
# Wi-Fi (dhcpcd, wpa_supplicant) and Bluetooth are left running for link play
# and headphones.
sync
killall -q -TERM nickel hindenburg sickel fickel adobehost foxitpdf iink fmon 2>/dev/null
i=0; while pidof nickel >/dev/null 2>&1 && [ $i -lt 20 ]; do usleep 250000; i=$((i+1)); done
killall -q -KILL nickel 2>/dev/null
# Keep the CPU awake and fast while playing.
echo performance >/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null

cd "$DIR"
while :; do
    rm -f "$DIR/.restart"
    # Link play: the menu writes one argument per line to .netplay. It's used
    # once, so a game that fails to connect doesn't get stuck in link mode.
    set --
    if [ -f "$DIR/.netplay" ]; then
        while IFS= read -r a; do [ -n "$a" ] && set -- "$@" "$a"; done <"$DIR/.netplay"
        rm -f "$DIR/.netplay"
        log "link play: $*"
    fi
    [ -f "$DIR/gba_bios.bin" ] && set -- --bios "$DIR/gba_bios.bin" "$@"
    ./EmeraldRecomp --rom "$ROM" --window "$@" >>"$LOG" 2>&1
    rc=$?
    log "exit $rc"
    [ -f "$DIR/.restart" ] || break   # the menu asked for a restart
    log "restart: $(cat "$DIR/.restart")"
done
sync

# --- restart Nickel ---
echo interactive >/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null
cd /
if [ -x /etc/init.d/on-animator.sh ]; then :; fi
( /usr/local/Kobo/hindenburg & ) >/dev/null 2>&1
LIBC_FATAL_STDERR_=1 /usr/local/Kobo/nickel -platform kobo -skipFontLoad >/dev/null 2>&1 &
[ -x /usr/local/Kobo/sickel ] && ( /usr/local/Kobo/sickel -platform kobo:noscreen & ) >/dev/null 2>&1
log "nickel restarted"
