#!/bin/sh
# KUAL action 1: merge the kit's settings into KOReader, then start KOReader.
. "$(dirname "$0")/common.sh"

[ -x "$KO/luajit" ] || die "KOReader is not installed in /mnt/us/koreader"
[ -d "$KIT/profile" ] || die "No profile in $KIT/profile (already set up?)"

# KOReader must not be running, or it would overwrite the settings on exit
if pidof reader.lua >/dev/null 2>&1; then
    kill -TERM $(pidof reader.lua) 2>/dev/null
    i=0
    while pidof reader.lua >/dev/null 2>&1 && [ $i -lt 20 ]; do sleep 1; i=$((i + 1)); done
    pidof reader.lua >/dev/null 2>&1 && die "Could not stop KOReader"
fi

say "Setting up KOReader..."
mkdir -p "$KO/settings/simpleui" "$KO/settings/SSH"
stamp=$(date +%Y%m%d-%H%M%S)
for f in settings.reader.lua settings/opdsplus.lua settings/kosync.lua settings/simpleui/sui_settings.lua; do
    [ -f "$KO/$f" ] && cp "$KO/$f" "$KO/$f.bak-kindlekit-$stamp"
done

cd "$KO" && ./luajit "$KIT/setup.lua" "$KIT/profile" >> "$LOG" 2>&1 || die "Setup failed, see kindle-kit/kindle-kit.log"

if [ -f "$KIT/profile/SSH/authorized_keys" ]; then
    touch "$KO/settings/SSH/authorized_keys"
    key=$(cat "$KIT/profile/SSH/authorized_keys")
    grep -qF "$key" "$KO/settings/SSH/authorized_keys" || echo "$key" >> "$KO/settings/SSH/authorized_keys"
    chmod 600 "$KO/settings/SSH/authorized_keys"
fi

# The profile holds passwords: remove it once applied
rm -rf "$KIT/profile"
say "Done. Opening KOReader..."
sleep 2
cd "$KO" && (setsid ./koreader.sh --kual >/dev/null 2>&1 < /dev/null &)
