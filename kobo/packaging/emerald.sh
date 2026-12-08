#!/bin/sh
# Starts Emerald from NickelMenu. Nickel is stopped while you play and started
# again when you quit. The Nickel stop/start steps follow KOReader's launcher.
PATH="/sbin:/bin:/usr/sbin:/usr/bin:/usr/lib"
DIR=$(cd "$(dirname "$0")" && pwd)
LOG="$DIR/emerald.log"
ROM="$DIR/emerald.gba"
[ -f "$ROM" ] || ROM=$(ls "$DIR"/*.gba 2>/dev/null | head -n 1)

log() { echo "$(date '+%F %T') $*" >>"$LOG"; }
[ -f "$LOG" ] && [ "$(wc -c <"$LOG")" -gt 524288 ] && mv -f "$LOG" "$LOG.1"
log "=== start"

if [ ! -f "$ROM" ]; then
    log "no ROM: put your Pokemon Emerald (USA) dump at $DIR/emerald.gba"
    exit 1
fi

# Find out which Kobo this is, the same way KOReader does.
[ -z "$PRODUCT" ] && export $(grep -s -e '^PRODUCT=' "/proc/$(pidof -s udevd)/environ")
[ -z "$PLATFORM" ] && export $(grep -s -e '^PLATFORM=' "/proc/$(pidof -s udevd)/environ")
[ -z "$PRODUCT" ] && PRODUCT=$(/bin/kobo_config.sh 2>/dev/null)
if [ -z "$PRODUCT" ] && [ -e /usr/libexec/platform/utils.sh ]; then
    . /usr/libexec/platform/utils.sh
    PRODUCT=$(get_product_name)
fi
export PRODUCT PLATFORM

# Started from somewhere other than Nickel: borrow the bits we need from it.
if pidof nickel >/dev/null 2>&1 && [ -z "$NICKEL_HOME" ]; then
    export $(grep -s -E -e '^(DBUS_SESSION_BUS_ADDRESS|NICKEL_HOME|WIFI_MODULE|LANG|INTERFACE)=' \
        "/proc/$(pidof -s nickel)/environ")
fi
log "product=$PRODUCT platform=$PLATFORM fw=$(cut -f3 -d, /mnt/onboard/.kobo/version 2>/dev/null)"

# --- stop Nickel ---
# Wi-Fi and Bluetooth stay up for link play and headphones.
sync
killall -q -TERM nickel hindenburg sickel fickel strickel fontickel adobehost foxitpdf iink fmon \
    nanoclock.lua memorylogger QtWebEngineProcess 2>/dev/null
i=0; while pidof nickel >/dev/null 2>&1 && [ $i -lt 16 ]; do usleep 250000; i=$((i+1)); done
killall -q -KILL nickel 2>/dev/null
# udev writes to this; with Nickel gone it would hang.
rm -f /tmp/nickel-hardware-status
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
    log "exit $?"
    [ -f "$DIR/.restart" ] || break   # the menu asked for a restart
    log "restart: $(cat "$DIR/.restart")"
done
sync

# --- restart Nickel ---
echo interactive >/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null
cd /
unset OLDPWD
[ -x /etc/init.d/on-animator.sh ] && ( /etc/init.d/on-animator.sh & ) >/dev/null 2>&1
if [ -e /etc/init.d/z-nickel-hardware-status ]; then
    # Newer firmware: use its own start scripts.
    unset LD_LIBRARY_PATH
    /etc/init.d/z-nickel-hardware-status
    sync
    /etc/rc.local
else
    export LD_LIBRARY_PATH="/usr/local/Kobo"
    rm -f /tmp/nickel-hardware-status
    mkfifo /tmp/nickel-hardware-status
    ( /usr/local/Kobo/hindenburg & ) >/dev/null 2>&1
    LIBC_FATAL_STDERR_=1 /usr/local/Kobo/nickel -platform kobo -skipFontLoad >/dev/null 2>&1 &
    [ "$PLATFORM" != "freescale" ] && udevadm trigger &
fi
log "nickel restarted"
