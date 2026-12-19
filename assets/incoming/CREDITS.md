# Meshy models

Generated with [Meshy](https://www.meshy.ai) (free plan) on 18 December 2026, licensed
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Credit: Meshy AI.

| Original (`raw/`) | In the game | Changes |
|---|---|---|
| `..._commando_hero_Indian_...fbx` | `assets/characters/commando.scn` | reduced to 10k triangles, scaled to 1.80 m, painted, rigged |
| `..._street_goon_chunky_...fbx` | `assets/characters/bandana_a/b/c.scn` | reduced to 6k triangles, scaled to 1.90 m, painted three ways, rigged |
| `..._modular_wall_section_of_...glb` | `assets/models/wall_fort_01.res`, `wall_fort_half.res` | one of two copies kept, reduced to 20k triangles, scaled to 4 m high, painted; also cut in half |
| `..._Indian_auto_rickshaw_...glb` | `assets/models/veh_auto_01.res` | reduced to 5k triangles, turned, scaled to 2.1 m high, painted |

The skeleton and animations on the characters come from Quaternius (CC0).
`decimated/` holds the reduced meshes as OBJ, facing -Z. Rebuild steps: top of `tools/meshy/meshy.gd`.
