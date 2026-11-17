#!/bin/bash
# Start the server on the next of several missions, one per session: each start (the nightly
# restart, a crash, a manual restart) moves on to the next, round and round.
#   tools/run_rotation.sh battleroyale.chernarusplus battleroyale.enoch battleroyale.nasdara
# With one mission it's just run_server.sh. The place in the list is kept in
# $STEAM/rotation.next (STEAM is /opt/dayz on the VPS), and the mission running now in
# $STEAM/rotation.current, for anything that needs to know.
set -e
source "$(dirname "$0")/common.sh"
[ $# -gt 0 ] || { echo "usage: $(basename "$0") <mission>..." >&2; exit 1; }
MISSIONS=("$@")
STATE="$STEAM/rotation.next"

next=0
[ -f "$STATE" ] && next="$(cat "$STATE" 2>/dev/null)"
[[ "$next" =~ ^[0-9]+$ ]] || next=0
pick="${MISSIONS[$((next % ${#MISSIONS[@]}))]}"
echo $(((next + 1) % ${#MISSIONS[@]})) > "$STATE"
echo "$pick" > "$STEAM/rotation.current"
echo "==> rotation: session on $pick (${#MISSIONS[@]} in the rotation: ${MISSIONS[*]})"
exec "$PROJECT_DIR/tools/run_server.sh" "$pick"
