# Fig Shmup

A roguelike vertical shoot-em-up made with Godot 4.7. Pick a craft (five to start with, five more to unlock), plot a path up a branching map, beat the boss at the end of every node, stack upgrades, and take down the mega boss at the top. When your ship is destroyed, the run is over.

## Play

Open the folder in Godot 4.7 and press F5.

| Action | Keyboard and mouse | Gamepad |
| --- | --- | --- |
| Move | WASD / arrows | Left stick / D-pad |
| Fire | Space / Z / left mouse button | A |
| Special | E / X | X |
| Focus (slow, precise) | Shift | LB |
| Pause | Esc / P | Start |

## Unlocks

| Craft | Goal |
|---|---|
| Recon Fighter | Beat your first boss |
| Vanguard Cruiser | Reach sector 3 |
| Drone Assault Ship | Beat the Broodcarrier |
| Tri-Wing Striker | Reach the mega boss |
| Prototype Flagship | Destroy the mega boss |

Every craft also has three paint jobs, earned with that craft: Crimson (beat 5 bosses), Toxic (reach the mega boss) and Royal Gold (destroy the mega boss). They change looks only.

## Good to know

Only the small bright dot on your ship can be hit. The shield recharges after 2.5 seconds without damage; the hull does not.

## Craft

| Craft | Style | Special |
| --- | --- | --- |
| Light Interceptor | Balanced twin cannons | Overdrive: double fire rate |
| Stealth Striker | Very fast, fragile, frequent criticals | Phase Dash: dash through anything |
| Heavy Assault | Slow, tough, short-range flak | Aegis Pulse: wipes nearby shots |
| Plasma Needle | Piercing rail shots | Solar Lance: full-height beam |
| Tactical Bomber | Homing drones | Swarm: 14 homing missiles |
| Recon Fighter | Quick, shots curve toward enemies | Signal Jammer: wipes shots and silences enemy guns |
| Vanguard Cruiser | Tough, wide wall of shots | Bulwark: throws enemy shots back |
| Drone Assault Ship | Three attack drones, weak gun | Hive Protocol: four extra drones |
| Tri-Wing Striker | Three-way cannons | Starburst: piercing bolts all around |
| Prototype Flagship | Exploding plasma shells | Event Horizon: a black hole that eats shots |

## The map

Each run gets a new map: ten rows of nodes across five sectors, with the mega boss above them. You pick a node, fight its waves and its boss, then choose from the nodes it links to. The map shows which boss guards each node, so you can plan the whole route.

| Node | What to expect |
| --- | --- |
| Patrol | A standard fight, then 1 of 3 upgrades |
| Asteroid Field | Rocks and twice the pickups, then 1 of 3 upgrades |
| Elite Hunt | Elite enemies and a tougher boss, then upgrades that are Rare or better |
| Supply Run | A light fight and a weaker boss. Repairs the hull instead of an upgrade |

Every boss you beat also repairs some hull.

## Where to change things

| What | File |
| --- | --- |
| Craft stats and paint jobs | `scripts/data/ship_data.gd` |
| Unlock goals | `scripts/unlocks.gd` (the goal text for a craft is in `ship_data.gd`) |
| Upgrades | `scripts/data/upgrade_data.gd` |
| Enemies | `scripts/data/enemy_data.gd` |
| Sectors, bosses and node types | `scripts/data/sector_data.gd` |
| Map size and layout | `scripts/game/star_map.gd` |
| Boss attacks | `scripts/game/boss.gd` |
| Art and sound | `assets/README.md` |

## Test

A bot plays full runs without opening a window:

```
godot --headless --path . res://tests/bot_run.tscn -- ship=interceptor runs=3 react=12
godot --headless --path . res://tests/unlock_check.tscn
```
