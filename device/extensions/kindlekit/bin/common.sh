#!/bin/sh
# Shared helpers for the kindle-kit KUAL actions.
KO=/mnt/us/koreader
KIT=/mnt/us/kindle-kit
CONF=/etc/init/koreader-autostart.conf
LOG=$KIT/kindle-kit.log

say() {
    echo "$(date '+%F %T') $*" >> "$LOG"
    if [ -x "$KO/fbink" ]; then
        "$KO/fbink" -q -p -m -y -8 "$*" 2>/dev/null
    else
        eips 1 35 "$*" 2>/dev/null
    fi
}

die() {
    say "ERROR: $*"
    exit 1
}
