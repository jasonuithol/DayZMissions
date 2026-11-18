# DayZ Missions

Scripted missions for DayZ dedicated servers on Linux, stable and Experimental. Missions are
server-side `init.c` scripting; some are pure vanilla, some load Workshop mods.

## Usage

```bash
tools/run_server.sh coastbikes            # deploy + start the right server for a mission
tools/run_client.sh coastbikes [ip]       # start the matching client (no launcher) and connect; default 127.0.0.1
tools/test.sh coastbikes                  # headless smoke test, prints the mission's log lines
tools/run_editor.sh [Mod ...]             # stable client offline with the DayZ Editor (+ our mods/<Mod>)
```

Each mission picks its game with `GAME=exp|stable` in `mission.conf` (default `exp`). Servers and
clients are expected in the Steam library under `~/.steam/debian-installation` (override with `STEAM`).

## Layout

- `missions/<name>.<terrain>/` - one folder per mission. Only the files that differ from
  vanilla go here (normally just `init.c`).
- `mods/` - our own small mods, packed into `build/` on demand and signed: `tools/build_mod.py`
  packs the PBO and `tools/sign_pbo.sh` signs it with DayZ Tools' `DSSignFile` run under
  Proton's Wine (no Windows needed). The private key is `~/.dayz-keys/tarbaby.biprivatekey`
  (never in the repo; `tools/sign_pbo.sh --create <name>` makes a new pair), the public
  `tarbaby.bikey` ships in each built mod's `keys/` and lands in the server's `keys/`.
- `lib/` - script shared between missions. Pull it into a mission's `init.c` with
  `#include "lib/Foo.c"`; `deploy.sh` inlines the file, because the engine can't resolve
  includes relative to the mission folder.
- `tools/` - deploy / run / test scripts.

`deploy.sh` builds `mpmissions/<name>.<terrain>` in the server folder: vanilla
`dayzOffline.<terrain>` files are symlinked and the mission's files copied over them.
The mission's persistence (`storage_1`) survives a redeploy, so a restart keeps bases, stashes
and characters; `tools/wipe.sh <mission>` deletes it (server stopped; asks first, `-y` doesn't),
as does `WIPE=1 tools/deploy.sh <mission>`, and `tools/test.sh` always does unless `KEEP=1`.
Missions whose spawner can see what already exists (`VehicleFactory.Existing()`, see roles)
only put back what is missing; the others simply spawn again on top of whatever persisted, so
wipe those before restarting.

## Mods

A mission opts into mods with a `mods.txt` next to its `init.c`: one `<workshop id> <@Name>`
per line, in load order. Subscribe to them in Steam; the scripts symlink them into the server and
client folders, install the server keys and pass `-mod=`. `NOMODS=1` ignores the file. A third
column `server` makes it a server-side mod: passed with `-serverMod=`, left out on clients, and
exempt from `vps_sync.sh`'s check that our own mods are on the Workshop.

## Missions

### coastbikes.chernarusplus
All seven motorbikes (`Motorbike_01` blue/red/yellow, `Motorbike_02` blue/green/red/yellow)
lined up 2 m apart on the coast highway half way between Chernogorsk and Elektrozavodsk,
with wheels, headlight, spark plug, colour matched shields and a full tank. In front of each
bike: enduro helmet (with visor and mouthguard), leather jacket, jeans, hiking boots, aviators
and leather gloves. Players spawn just behind the line-up, at 09:00.

The road isn't hard-coded: `RoadFinder` searches outwards from an anchor point for the nearest
asphalt, then works out the centre line and heading, so moving `ANCHOR` moves the whole scene.

### helihunt.chernarusplus (stable 1.29, modded)
Hunters and hunted. Six MBM Honda CRF450R dirt bikes with riding gear lined up on the coast
highway, and 30 m either side of them a UH-1H Huey (6 seats, rear doors left off for door
gunners) and an MH-6 Little Bird (4 seats) with every fluid topped up (Expansion helicopters
need hydraulic fluid as well as fuel). Beside each helicopter: military clothing, a loaded M4A1
and SVD, spare magazines, ammo and kit. Passengers can shoot from the helicopters.

Subscribe in Steam to: CF, Dabs Framework, DayZ-Expansion-Licensed, -Core and -Vehicles,
MBM_HondaCRF450R, Survivor Animations and Vehicle Shooting (ids in `mods.txt`).

- It runs on stable because, as of 2026-09-21, Expansion and Dabs don't compile on 1.30
  Experimental (1.30 reworked the vehicle script API). Expansion's own motorbikes are disabled
  in the mod (`scope 0`), hence the Honda.
- Vehicle Shooting only allows pistols, in vehicles with vanilla seat animations. Our own
  VehicleShootingAnywhere opens it up to every passenger seat and every firearm. It has its own
  repo, `~/Projects/DayZVehicleShootingAnywhere`: `mods/VehicleShootingAnywhere` is a symlink
  into it, built into `build/` by `tools/build_mod.py` and listed as `local` in `mods.txt`.
  Players get it from the Workshop.
- `mods/HeliHuntCompat` retunes the Honda's steering and tyres (more lock, faster response, open
  centre differential, more grip) - the values are in `mods/HeliHuntCompat/config.cpp`.
- The bikes are the handlebar variants, which need Survivor Animations for the riding pose;
  the `MBM_HondaCRF450_W_<Colour>` ones have a steering wheel and don't.

### roles.chernarusplus (stable 1.29)
Vanilla Chernarus, but every new character spawns as one of 22 roles - police officer, doctor,
nurse, paramedic, soldier, military police, sniper, tank crew, pilot, technician, tradesman,
hunter, hiker, motorcyclist, firefighter, lumberjack, prisoner, journalist, athlete, executive,
NBC specialist, medieval re-enactor - in the matching outfit with a few things that fit the job
(the doctor's first-aid kit is stocked, the lumberjack holds an axe, the police officer has
handcuffs and a radio...). No guns. Vanilla freshie basics (bandage, chemlight, fruit) on top.
And 150 ready-to-drive cars and trucks, every part fitted and every fluid full, at the vanilla
vehicle spawn points (spread evenly over the ~380 the map defines). Plus Expansion vehicles where
they belong: buses at bus stations, schools, the ferris wheels, town squares (three or more kiosks
together in a big town) and the big summer camps; tractors at the big metal sheds, long barns and
cowsheds; Vodniks at military sites with water within 150 m (checked in game); and an LHD
assault ship anchored 300-650 m off every port (the pier-crane clusters: Chernogorsk, Elektro,
Berezino, Svetlojarsk). And a DayZ Expansion helicopter
on each of the five helipads on the map - Huey, Little Bird, Merlin and Gyrocopter, each once,
plus a random fifth, shuffled - which is why this mission loads CF, Dabs Framework and the
Expansion mods (`mods.txt`): Licensed, Core, AI, Navigation (map on M, compass, GPS), Groups
(parties with markers), Vehicles, Missions (airdrops with map markers: first 5 min after start,
then hourly, `MissionSettings.json` / `AirdropSettings.json` in the server's
`profiles/ExpansionMod/Settings/`). Expansion Quests was tried and dropped (2026-09-28); its
seeded example quests are still under `profiles/ExpansionMod/Quests/` on the box, unused.
AI patrols are configured in
`expansion/settings/AIPatrolSettings.json` **inside the mission folder** (Expansion generates a
default one there; ours in `missions/roles.chernarusplus/expansion/settings/` replaces it on
every deploy): sentries and squads spawn at police stations, military towers, barracks, tents,
heli crashes and contaminated zones when a player comes within 1 km, roaming survivors
(random friendly/hostile) along the coast, and our own squads - NWAF, Balota, Tisy,
Zelenogorsk base, the Chernogorsk camp - plus three roaming Raider bands (coast road,
north-east, the summer camps). Faction loadouts live in `profiles/ExpansionMod/Loadouts/`.
The map settings (`expansion/settings/MapSettings.json`, same place) are Expansion's defaults;
server markers were tried for the roadside military tent sites and dropped - Expansion draws its
own markers at every zoom, unlike the map's built-in landmark layers, and matching them needed a
client mod that wasn't worth it. Passengers can shoot from every vehicle (Vehicle Shooting +
Survivor Animations + our `VehicleShootingAnywhere`, as in helihunt). Players spawn at the vanilla coastal spawn points.

The roles themselves are a mod since 2026-11-10: **DayZ of Our Lives**
(`~/Projects/DayZOfOurLives`, its own repo; `mods/DayZOfOurLives` links to it), loaded
server-side (`local @DayZOfOurLives server` in `mods.txt`), so players download nothing. The
server writes the roles to `profiles/DayZOfOurLives/Roles.json` on first start: one entry per
role with `clothing` and `items` (each item can have `attachments`, `cargo` and `hands: true`),
`"A|B|C"` picks one at random. `tools/test.sh roles` still checks every class name exists and
every container takes what it is given (`DOOL_Roles.Validate`). The cars come from `vehicles.json`
via `tools/vehicle_spots.py roles` (see bikespawns below).

### roles.nasdara (stable)

`roles` moved to Nasdara: this is what the public server runs. Same 22 roles and the same idea, with
what's map-specific redone: 200 vehicle spots generated from Nasdara's own map data
(`tools/vehicle_spots.py`; no LHDs or water requirement for the Vodniks, there's next to no water),
and a helicopter at each of the three helipads (`objprobe.nasdara -findmodel=decal_heli`). Two pads
have objects standing on them, so those aircraft park on clear ground beside the H. Expansion
generates Nasdara-aware AI patrols and airdrops by itself, so `expansion/settings/` isn't overridden.
`db/events.xml` is vanilla with the six car and truck `max` values raised; loot is otherwise vanilla,
plus the Hand Truck and Molotov entries in `custom/`. Mods: the `roles` list plus Expansion Book, Name
Tags, Hand Truck and Molotov.

It also loads the main **DayZ-Expansion** mod (2116151222, since 2026-11-18) for its killfeed: the switch
is in Core's `NotificationSettings.json` (`EnableKillFeed`, one flag per cause of death), but only
this mod reads it. Its other features are on with Expansion's defaults - every third street lamp lit
all night, the death screen with your life's stats, the player list, autorun and earplug keybinds -
except the Expansion logo and intro scene in the main menu (`UseExpansionMainMenuLogo` /
`UseExpansionMainMenuIntroScene` 0 in the server's `profiles/ExpansionMod/Settings/GeneralSettings.json`,
which is shared by every mission on the box). A client only gets those once it has joined; until
then it uses Expansion's defaults, so a game started with the mods shows the Expansion menu until
you join. The battle royale missions (all three maps) load it too, with the same file. Its "Mapping"
(the reworked Chernarus: about 50 map edits, most with collision) is empty in that file, because it
was generated on Nasdara; Expansion only refills it when upgrading an older file, so Chernarus
stays as vanilla. A fresh profile started on Chernarus would get the edits - copy the file back.

### roles-exp.chernarusplus (1.30 Experimental)
The same roles on 1.30, without the cars. 1.30 has motorbikes but, as of 2026-09-23, also
zombie attacks that land from where the attack started and doors whose interaction point is
off - so the stable one above is the mission to play until that is fixed. `roles.json` differs
slightly (1.30's first-aid kit holds one more item, and has the waterskin).

### bikespawns.chernarusplus (1.30 Experimental)
Vanilla Chernarus with about 160 ready-to-ride motorbikes, one per spot: mopeds (`Motorbike_01`)
outside schools, police stations, shops, hospitals, petrol stations and some apartment blocks in
the built-up towns, dirt bikes (`Motorbike_02`) at rail warehouses, big garages, trail-head
shelters and one per summer camp. Each bike gets a
clear patch of ground near its building - the kerb of the nearest road if there is one, otherwise
open ground, and failing that a roof, platform or floor (never clipped into walls). A bike that
drops through an interior floor is respawned on open ground, and if that keeps swallowing it, on
the building's roof - the occasional rooftop bike is a feature.

`vehicles.json` holds the rules (building classes or vanilla spawn events, vehicle types, count
per spot, how built-up the area must be, spacing, a cap per rule, `cluster` to use the centre of
groups of buildings, `near_water` and `offshore` for the game to check); `tools/vehicle_spots.py
bikespawns` turns them into `spots.json` using the vanilla `mapgrouppos.xml` /
`cfgeventspawns.xml`, and `lib/VehicleSpots.c` does the placement in game (waits 20 s after
start, spawns in batches, respawns anything that came up empty or fell through a floor). With
persistence, a spot that still has one of its vehicle types parked at it (within 10 m of a
vanilla spawn point, 150 m of a building, 1.6 km off a port) is left alone - the mission's
factory supplies the list of existing vehicles via `Existing()`; roles reads Expansion's
`CarScript.s_Expansion_AllVehicles`, and the vanilla-only missions have no such list, so they
respawn everything and want a wipe on restart. One more thing persistence needs: the central
economy culls vehicles of an event's types down to that event's `max`, so roles carries a
`db/events.xml` (vanilla, with the six car/truck events' `max` raised to 100 - `nominal` is
untouched) or the ~150 cars at the vanilla spawn points quietly vanish between restarts.
`deploy.sh` merges such a folder over the vanilla one file by file. `[Census]` in the script
log every 10 minutes counts what is on the server.
Re-run the tool after editing the rules. `tools/test.sh bikespawns` reports upright / fuelled /
fallen-through counts; `TEST_ARGS=-bikelimit=N` caps a test run.

### roadprobe.chernarusplus / objprobe.chernarusplus
Dev tools. `roadprobe` scans north-south columns and logs the surface types (1.30).
`objprobe` (stable) lists map objects around a point (`TEST_ARGS=-probe=x,z,radius,filter`;
within 20 m it also shows nameless terrain objects - decals, rocks, sandbags - with their
model and size), finds every object on the map by model name (`-findmodel=decal_heli`),
raycasts a point (`-ray=x,z`), prints an ASCII map of surface types (`-surf=x,z,radius,step`)
or every named place on the map with type and position (`-names=1`; the names are Russian).

## Writing missions - things learned

- Roads report surface type `asphalt_ext` via `SurfaceGetType3D`. Asphalt where
  `SurfaceRoadY - SurfaceY > 0` is a roof/platform, not a road.
- Enforce Script has no `%` for this usage and dislikes array literals as call arguments
  or containing non-constants - build arrays with `Insert`.
- A server with an `init.c` compile error hangs rather than exits; `test.sh` detects this.
- `-missiontest` on the command line is the convention for "log state after 20 s and quit".
- `GetMissionFolderPath()` is empty on a dedicated server; the path handed to
  `CreateCustomMission` (`./mpmissions/<mission>/mission.c`) is the way to find mission files.
- `JsonFileLoader<T>` maps JSON keys to class members; `set` is a reserved word. On 1.29 it
  won't take mission-script classes, and `JsonSerializer.ReadFromString` fills nothing if the
  object arrives through a `Class`-typed parameter - deserialise with a typed variable
  (`lib/JsonFile.c`). 1.29 also needs `$CurrentDir:` on mission file paths.
- Vehicles created in the first ~10 s after server start end up with no fuel and can't be
  filled later, ever. `Fill()` right after `CreateObjectEx` also reads back as 0 for a moment
  even when it worked. Spawn vehicles from a `CallLater`, and check fuel a few seconds on.
- `IsBoxCollidingGeometry` + `SurfaceY`/`SurfaceRoadY` (roads and roofs) is enough to find
  clear ground; see `lib/Placement.c`.
- Expansion's LHD logs a "Virtual Machine Exception" on 1.29 from its own `DeferredInit`
  (`CallLater(Update)` with the wrong signature) - the mod's bug, the ship still works.
- There is no ski resort on Chernarus (no ski-lift or chalet classes in the map data).
- The server process names its main thread `enfMain`, so `pgrep DayZServer` finds nothing;
  match on the command line (`ps -eo rss,args | grep '[D]ayZServer'`) to watch its memory.
- The DayZ launcher under Proton: browsing, Workshop matching and mod downloads work, the
  join-password dialog crashes it (Windows-only .NET API), and it scans the game root for `@*`
  folders and treats them as local mods (breaks Workshop matching - keep links elsewhere).
  Workshop items need the `Mod` tag (SteamCMD can't set tags: `tools/workshop_tags.py`) and
  should ship `meta.cpp` but no `mod.cpp`. A SteamCMD login logs the desktop client off.
- `foreach` over an array that comes from a function call (`foreach (X x : Foo())`) or from a
  member of a loop variable is unreliable: it raised "Virtual Machine Exception" and made a
  weighted random pick return the first element every time. Index loops are safe.

## The public server (VPS)

One of two **setups** runs on a rented Linux VPS (4 vCPU / 8 GB / 60 GB) as `dayz.service`. A
setup, `tools/setups/<name>.conf`, is the mission plus the server name and `MOTD` that go with
it (`MISSION` needs the full name: a bare `roles` resolves to Chernarus):

| Setup | Mission | What |
|---|---|---|
| `uber-everything` | `roles.nasdara` | the spawn roles, Expansion vehicles, helicopters, AI, airdrops and killfeed, Vehicle Shooting and all our mods; persistent |
| `battle-royale` | `battleroyale.nasdara` | solo rounds from `~/Projects/DayZBattleRoyale` (lobby, shrinking circle, supply drops, killfeed) |

`SETUP=` in `tools/vps.conf` names the one the VPS runs. `tools/vps_switch.sh` lists them
and shows which one is live; `tools/vps_switch.sh <setup>` switches (refusing while anyone is on,
`FORCE=1` to override): it sets `SETUP=` and runs `vps_sync.sh`, which restarts the server on the
other mission. Each mission keeps its own world (its own `storage_1`), so switching back resumes
it. The host, admin password and ports live in `tools/vps.conf` (git-ignored; see
`vps.conf.example`) and, on the box, in `/opt/dayz/vps.env` (with `SETUP` and `MISSION`). No join password: the DayZ launcher's password
dialog crashes under Proton (`PlatformNotSupportedException`), so a passworded server can't
be joined through the launcher on Linux at all; use the whitelist if it ever needs closing. Live since 2026-09-25, game port
2302 and Steam query port 27016 reachable from the internet. It runs at ~7 GB RSS with its 16 mods, whether or
not anyone is on, and leans on a 4 GB swapfile: fine for a handful of players, more RAM is the fix
for a bigger group. The box is DayZ-only (reinstalled 2026-11-08, replacing a Valheim server). The server clock is `TIMEZONE` from
`vps.conf` (Australia/Brisbane). It is persistent: `dayz-restart.timer` restarts it nightly
at 05:00 (the redeploy keeps `storage_1`; cars and helicopters are only added where they are
missing). There is no scheduled wipe (the weekly one was turned off on 2026-11-09;
`vps_install.sh` keeps `dayz-wipe.timer` disabled). The timer fires 30 minutes early and runs
`tools/server_cycle.sh` on the box, which
warns everyone in game at 30, 10, 5 and 1 minutes through BattlEye RCon (`tools/rcon.py`;
`RCON_PASSWORD`/`RCON_PORT` in `vps.conf`, written to `battleye/beserver_x64.cfg` by
`run_server.sh` at each start; the host firewall keeps that port closed to the internet -
only ssh, the game ports and the query port are open) and then does the deed - anyone still on is kicked when the
server stops. `tools/vps_restart.sh` and `tools/vps_wipe.sh` start the same countdown by
hand (`-n` skips the warnings, `-c` cancels a running countdown); `tools/vps_players.sh`
shows who is on. The setup's `MOTD` (lines separated by `|`) tells players the restart time; it
lands in the generated `serverDZ.roles.cfg` as `motd[]` every 5 minutes.

- `tools/vps_sync.sh` ships the stable server, the mission's Workshop mods, this project and
  the signed builds of our mods to `/opt/dayz` (a Steam-library layout, `STEAM=/opt/dayz`) and
  (re)installs the service; re-run it after any change. A mission or mod linked in from another
  project (`missions/battleroyale.nasdara`) is shipped as the files themselves. `SKIP_INSTALL=1` only ships files;
  `NO_BUILD=1` ships `build/` as it is (a rebuild overwrites PBOs a running local server has open).
  No SteamCMD on the VPS (it can't fetch DayZ's server or Workshop mods anonymously).
- Logs: `journalctl -u dayz -f`; script log in `/opt/dayz/steamapps/common/DayZServer/profiles/`.
- Connect: `tools/run_client.sh roles.nasdara <host> <password>`; everyone else uses DZSA's direct
  connect or the in-game browser. The sixteen mods, including our own VehicleShootingAnywhere,
  Hand Truck and Molotov (on the Workshop; published with `tools/workshop_publish.sh` via SteamCMD - first run from a
  real terminal for the Steam Guard prompt, later runs use cached credentials), are installed
  by the launcher. The server loads our own signed builds (`local` in `mods.txt`); their
  `meta.cpp` carries the Workshop id, so launchers match them. After changing one of those mods,
  publish it and sync the VPS together: the server and players need the same build.

## Open items

- **Helipads** - Chernarus has exactly five, all `decal_heli_army.p3d` (a nameless terrain
  object; `objprobe -findmodel=decal_heli` lists them): Chernogorsk camp 7236/3063, Balota
  5030/2356 and 5055/2333, Vybor military base 4156/11028 and 4169/10991. All have a helicopter
  in `roles`. Expansion's planes (An-2, C-130J) are `scope 0` like its bikes - not spawnable.
- **helihunt bike handling** - the CRF450R still slides; the current tuning (grip 1.9, 38 deg lock,
  faster steering, open centre diff) is in `mods/HeliHuntCompat/config.cpp` and hasn't been judged
  in game yet. Next experiment: put the centre differential back to `DIFFERENTIAL_LOCKED`.
- **Expansion on 1.30** - recheck the DayZ-Expansion-Vehicles(-Experimental) change notes; once it
  compiles on 1.30, helicopters and the vanilla bikes can share one mission.
- **Friend pack** - other players need the Workshop mods plus a copy of `build/@HeliHuntCompat`;
  a zip + Windows launch shortcut would make that easier.
- **Multiplayer spawns** - both missions spawn everyone on the same spot; spread them out, or give
  hunters and riders separate spawns.
