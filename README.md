# Fig Shmup

A roguelike vertical shoot-em-up made with Godot 4.7. Pick one of five craft, choose your route through five sectors, stack upgrades, and beat a boss at the end of each sector. When your ship is destroyed, the run is over.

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
| Vanguard | Balanced twin cannons | Overdrive: double fire rate |
| Wraith | Very fast, fragile, frequent criticals | Phase Dash: dash through anything |
| Bulwark | Slow, tough, short-range flak | Aegis Pulse: wipes nearby shots |
| Lancer | Piercing rail shots | Solar Lance: full-height beam |
| Hive | Homing drones | Swarm: 14 homing missiles |

## Where to change things

| What | File |
| --- | --- |
| Craft stats | `scripts/data/ship_data.gd` |
| Upgrades | `scripts/data/upgrade_data.gd` |
| Enemies | `scripts/data/enemy_data.gd` |
| Sectors, bosses and routes | `scripts/data/sector_data.gd` |
| Art and sound | `assets/README.md` |

## Test

A bot plays full runs without opening a window:

```
godot --headless --path . res://tests/bot_run.tscn -- ship=vanguard runs=3 react=12
```
