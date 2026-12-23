# Swapping in art and sound

Save a file under the name below and the game uses it in place of the placeholder. No code changes needed. Images can be `.png`, `.webp` or `.svg`; sounds can be `.ogg`, `.wav` or `.mp3`.

| File (inside `assets/`) | Notes |
| --- | --- |
| `ships/interceptor`, `assault`, `stealth`, `bomber`, `needle`, `recon`, `vanguard`, `dronelord`, `triwing`, `flagship`, `drone` | Facing up |
| `ships/<craft>_crimson`, `<craft>_toxic`, `<craft>_gold` | Paint jobs. If one is missing, the normal art is used |
| `enemies/drone`, `dart`, `swarmer`, `weaver`, `gunner`, `kamikaze`, `mine`, `shield`, `turret`, `bomber`, `pylon` | Facing down |
| `enemies/asteroid`, `asteroid_2`, `asteroid_3` | Picked at random |
| `bosses/warden`, `gunner_prime`, `scrapjaw`, `broodcarrier`, `tempest`, `bastion`, `longshot`, `dreadnought` | Facing down |
| `bosses/singularity` | The mega boss, facing down |
| `map/patrol`, `asteroids`, `elite`, `supply`, `mega` | Map icons |
| `bullets/interceptor`, `assault`, `stealth`, `bomber`, `needle` | Main shot of each craft, facing up |
| `bullets/drone`, `bullets/swarm` | Escort drone shots, and the Tactical Bomber's Swarm missiles. Facing up |
| `bullets/enemy`, `enemy_diamond`, `enemy_fire` | Enemy shots, facing up |
| `fx/impact`, `fx/explosion`, `fx/ring` | Hits, kills and shockwaves. The ring is grey so the game can tint it |
| `fx/dash`, `fx/charge` | Glow around the ship during Phase Dash, Overdrive and Solar Lance |
| `pickups/scrap`, `pickups/repair` | |
| `backgrounds/sector_1` to `sector_5` | Tiles vertically |
| `upgrades/<id>` | Square icons. Ids are in `scripts/data/upgrade_data.gd` |
| `audio/shoot`, `hit`, `explode`, `boom`, `hurt`, `pickup`, `special`, `select`, `warning`, `music` | |

For an animation, save the frames side by side in one image with no gaps and add `_strip<count>` to the name, such as `enemies/gunner_strip5.png`. This works for ships, enemies and bosses. Delete the `_strip` file if you go back to a single image.

For large, detailed images, select the file in Godot, turn on Mipmaps > Generate in the Import tab, and click Reimport. It keeps them smooth when they are drawn small.

Shot sizes are set by `ART_SCALE` in `scripts/game/bullets.gd`.

Images are scaled to the size of the thing they replace. To make one bigger, change `size` in `ship_data.gd` or `radius` in `enemy_data.gd` or `sector_data.gd` (`radius` also changes how easy an enemy is to hit).
