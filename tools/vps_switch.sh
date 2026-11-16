#!/bin/bash
# Switch the public server to another setup (tools/setups/<name>.conf: its mission, name and
# MOTD), or show which one it runs.
#   tools/vps_switch.sh                  lists the setups, and which one the VPS runs
#   tools/vps_switch.sh battle-royale    switches: ships it with vps_sync.sh and restarts
# Each setup's mission keeps its own world (its own storage folder), so switching back picks
# up where that one left off. Refuses while anyone is on (FORCE=1 switches anyway, kicking
# them) and leaves SETUP= in tools/vps.conf as it was if the sync fails.
source "$(dirname "$0")/common.sh"
CONF="$PROJECT_DIR/tools/vps.conf"
load_vps_conf || exit 1
WANT="$1"

live="$(ssh "$VPS" "grep -E '^(SETUP|MISSION)=' /opt/dayz/vps.env" 2>/dev/null | tr '\n' ' ')"
echo "VPS runs: ${live:-?}"
if [ -z "$WANT" ]; then
	for f in "$PROJECT_DIR"/tools/setups/*.conf; do
		name="$(basename "$f" .conf)"
		mission="$(sed -n 's/^MISSION=//p' "$f")"
		echo "  $name ($mission)$([ "$name" = "$SETUP" ] && echo '  <- vps.conf')"
	done
	exit 0
fi

[ -f "$PROJECT_DIR/tools/setups/$WANT.conf" ] || { echo "no tools/setups/$WANT.conf" >&2; exit 1; }

players="$("$PROJECT_DIR/tools/vps_players.sh" 2>/dev/null)"
if [ "$players" != 0 ] && [ -z "$FORCE" ]; then
	echo "players online: ${players:-? (no answer)} - not switching while anyone is on (FORCE=1 to switch anyway)" >&2
	exit 1
fi

old="$SETUP"
sed -i "s/^SETUP=[^ #]*/SETUP=$WANT/" "$CONF"
echo "==> switching the VPS from ${old:-?} to $WANT"
if ! "$PROJECT_DIR/tools/vps_sync.sh"; then
	sed -i "s/^SETUP=[^ #]*/SETUP=$old/" "$CONF"
	echo "sync failed; vps.conf is back on $old (the VPS may need tools/vps_sync.sh to get back to it)" >&2
	exit 1
fi
echo "==> the VPS now runs $WANT"
