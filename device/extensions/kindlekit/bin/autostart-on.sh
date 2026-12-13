#!/bin/sh
# KUAL action 2: start KOReader automatically after every boot.
. "$(dirname "$0")/common.sh"

[ -x "$KO/koreader.sh" ] || die "KOReader is not installed"
[ -f "$KIT/koreader-autostart.conf" ] || die "Missing $KIT/koreader-autostart.conf"

say "Enabling KOReader on boot..."
mntroot rw || die "Could not make the system partition writable"
cp "$KIT/koreader-autostart.conf" "$CONF" && chmod 644 "$CONF"
ok=$?
sync
mntroot ro
[ $ok -eq 0 ] || die "Could not install the boot hook"
say "Done. Rebooting..."
sleep 3
reboot
