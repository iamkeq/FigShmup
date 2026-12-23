# Swapping in art and sound

Save a file under the name below and the game uses it in place of the placeholder. No code changes needed. Images can be `.png`, `.webp` or `.svg`; sounds can be `.ogg`, `.wav` or `.mp3`.

| File (inside `assets/`) | Notes |
| --- | --- |
| `ships/interceptor`, `assault`, `stealth`, `bomber`, `needle`, `drone` | Facing up |
| `enemies/drone`, `weaver`, `gunner`, `rammer`, `spinner`, `sniper`, `carrier`, `asteroid` | Facing down |
| `bosses/warden`, `scrapjaw`, `tempest`, `dreadnought`, `singularity` | Facing down |
| `bullets/player`, `bullets/enemy` | Square, facing up |
| `pickups/scrap`, `pickups/repair` | |
| `backgrounds/sector_1` to `sector_5` | Tiles vertically |
| `upgrades/<id>` | Ids are in `scripts/data/upgrade_data.gd` |
| `audio/shoot`, `hit`, `explode`, `boom`, `hurt`, `pickup`, `special`, `select`, `warning`, `music` | |

For an animation, save the frames side by side in one image with no gaps and add `_strip<count>` to the name, such as `enemies/gunner_strip5.png`. This works for ships, enemies and bosses. Delete the `_strip` file if you go back to a single image.

For large, detailed images, select the file in Godot, turn on Mipmaps > Generate in the Import tab, and click Reimport. It keeps them smooth when they are drawn small.

Images are scaled to the size of the thing they replace. To make one bigger, change `size` in `ship_data.gd` or `radius` in `enemy_data.gd` or `sector_data.gd` (`radius` also changes how easy an enemy is to hit).
