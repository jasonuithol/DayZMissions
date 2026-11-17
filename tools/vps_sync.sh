#!/bin/bash
# Ship the DayZ server, the mission's Workshop mods and this project to the VPS and
# (re)install the systemd service there. Re-run after any change; rsync only sends
# what differs. Needs tools/vps.conf (see vps.conf.example) and key-based ssh.
# SKIP_INSTALL=1 only ships the files.
#
# VPS layout mirrors a Steam library so the tools work unchanged with STEAM=/opt/dayz:
#   /opt/dayz/steamapps/common/DayZServer            the stable server (from this machine)
#   /opt/dayz/steamapps/workshop/content/221100/<id>  the mods the mission lists
#   /opt/dayz/DayZMissions                           this project
set -e
source "$(dirname "$0")/common.sh"
load_vps_conf || exit 1
# MISSION can list several missions that take turns, a session each (tools/run_rotation.sh)
ROTATION="$MISSION"
MISSIONS=()
for m in $ROTATION; do
	resolve_mission "$m"
	[ "$GAME" = stable ] || { echo "the VPS runs the stable server; $MISSION is GAME=$GAME" >&2; exit 1; }
	MISSIONS+=("$MISSION")
done
MISSION="${MISSIONS[*]}"

# a "local" mod that isn't on the Workshop yet would make the public server unjoinable
# through the launcher (it can't fetch the mod), so refuse to ship such a mods.txt. Server-side
# mods are exempt: players never download them.
for m in "${MISSIONS[@]}"; do
	while read -r id name kind; do
		[ "$id" = local ] || continue
		[ "$kind" = server ] && continue
		[ -s "$PROJECT_DIR/mods/${name#@}/workshop.id" ] || { echo "$name is in $m/mods.txt but has no mods/${name#@}/workshop.id - publish it first (tools/workshop_publish.sh), or take it out of mods.txt" >&2; exit 1; }
	done < "$PROJECT_DIR/missions/$m/mods.txt"
done

REMOTE=/opt/dayz
# everything on the box belongs to the dayz user; without --chown rsync (as root) would
# recreate the files under this machine's uid and the server could no longer deploy
RSYNC="rsync -az --info=progress2 --delete --chown=dayz:dayz"

echo "==> server ($SERVER_DIR)"
# the dayz user has to exist before the first rsync --chown
ssh "$VPS" "id -u dayz >/dev/null 2>&1 || useradd --system --home-dir $REMOTE --shell /usr/sbin/nologin dayz; mkdir -p $REMOTE/steamapps/common $REMOTE/steamapps/workshop/content/221100"
# (the generated serverDZ.<mission>.cfg is the VPS's own, made by run_server.sh at each start)
$RSYNC --exclude 'profiles/' --exclude 'mpmissions/*/storage_*' --exclude 'mpmissions/[!d]*' --exclude 'serverDZ.*.cfg' \
	"$SERVER_DIR/" "$VPS:$REMOTE/steamapps/common/DayZServer/"

echo "==> mods for $MISSION"
declare -A shipped=()
for m in "${MISSIONS[@]}"; do
	[ -f "$PROJECT_DIR/missions/$m/mods.txt" ] || continue
	while read -r id name kind; do
		case "$id" in ""|\#*|local) continue ;; esac
		[ -n "${shipped[$id]:-}" ] && continue
		shipped[$id]=1
		echo "    $name ($id)"
		$RSYNC "$WORKSHOP_DIR/$id/" "$VPS:$REMOTE/steamapps/workshop/content/221100/$id/"
	done < "$PROJECT_DIR/missions/$m/mods.txt"
done

echo "==> project (with the signed builds of our own mods)"
# NO_BUILD=1 ships build/ as it is (rebuilding overwrites PBOs a running local server has open)
[ -n "$NO_BUILD" ] || for m in "$PROJECT_DIR"/mods/*/; do "$PROJECT_DIR/tools/build_mod.py" "$m" "$PROJECT_DIR/build" >/dev/null; done
# --copy-unsafe-links: a mission or mod that links into another project (missions/battleroyale.nasdara
# -> ../../DayZBattleRoyale/mission) arrives as the files themselves, not a link to nothing
$RSYNC --copy-unsafe-links --exclude '.git/' --exclude 'tools/vps.conf' "$PROJECT_DIR/" "$VPS:$REMOTE/DayZMissions/"

ssh "$VPS" "chown -R dayz:dayz $REMOTE"

if [ -n "$SKIP_INSTALL" ]; then
	echo "==> files shipped; SKIP_INSTALL set, not installing the service (restart it to pick up changes)"
	exit 0
fi

echo "==> installing the service"
# the remote shell re-parses the command line, so every value is shell-quoted
ssh "$VPS" "SETUP=$(printf %q "$SETUP") MISSION=$(printf %q "$MISSION") SERVER_NAME=$(printf %q "$SERVER_NAME") \
	SERVER_PASSWORD=$(printf %q "$SERVER_PASSWORD") ADMIN_PASSWORD=$(printf %q "$ADMIN_PASSWORD") \
	GAME_PORT=$(printf %q "$GAME_PORT") QUERY_PORT=$(printf %q "$QUERY_PORT") \
	MOTD=$(printf %q "$MOTD") TIMEZONE=$(printf %q "$TIMEZONE") \
	RCON_PASSWORD=$(printf %q "$RCON_PASSWORD") RCON_PORT=$(printf %q "$RCON_PORT") bash -s" < "$PROJECT_DIR/tools/vps_install.sh"
