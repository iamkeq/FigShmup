# Fig Shmup

A roguelike vertical shoot-em-up made with Godot 4.7. Pick one of five craft, plot a path up a branching map, beat the boss at the end of every node, stack upgrades, and take down the mega boss at the top. When your ship is destroyed, the run is over.

## Play

Open the folder in Godot 4.7 and press F5.

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move | WASD / arrows | Left stick / D-pad |
| Fire | Space / Z | A |
| Special | E / X | X |
| Focus (slow, precise) | Shift | LB |
| Pause | Esc / P | Start |

Only the small bright dot on your ship can be hit. The shield recharges after 2.5 seconds without damage; the hull does not.

## Craft

| Craft | Style | Special |
| --- | --- | --- |
| Light Interceptor | Balanced twin cannons | Overdrive: double fire rate |
| Stealth Striker | Very fast, fragile, frequent criticals | Phase Dash: dash through anything |
| Heavy Assault | Slow, tough, short-range flak | Aegis Pulse: wipes nearby shots |
| Plasma Needle | Piercing rail shots | Solar Lance: full-height beam |
| Tactical Bomber | Homing drones | Swarm: 14 homing missiles |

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
| Craft stats | `scripts/data/ship_data.gd` |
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
```
