#!/bin/sh
# KUAL action: stop starting KOReader at boot.
. "$(dirname "$0")/common.sh"

[ -f "$CONF" ] || die "KOReader was not set to start on boot"
mntroot rw || die "Could not make the system partition writable"
rm -f "$CONF"
sync
mntroot ro
say "KOReader will no longer start on boot"
