# Structure and decisions

| File | Job |
|---|---|
| `scripts/main.gd` | Menu → intro → street 1 → street 2 → airport |
| `scripts/world/level.gd` | Rules: timer, missiles, chains, stars, win and lose |
| `scripts/world/level_data.gd` | Layout, light and goon positions of the three levels |
| `scripts/world/building.gd`, `vehicle.gd`, `debris.gd` | Things that break |
| `scripts/world/landmarks.gd` | Places inspired by Pune (they never break) |
| `scripts/world/props.gd` | Stalls, scooters, trees, lamps: MultiMesh |
| `scripts/weapons/missile.gd` | Steering the missile |
| `scripts/characters/avatar.gd`, `avatar_defs.gd` | One skeleton, all avatars, AnimationTree |
| `scripts/characters/cast_baker.gd` | Builds `assets/characters/*.scn` from the GLB files (development only) |
| `scripts/core/slowmo.gd` | Speed of time; changed only here |
| `scripts/core/quality.gd` | Low / Medium / High; drops by itself when fps is low, unless the player has chosen |

- **Stars:** 2 / 4 / 6 goons with one missile = 1 / 2 / 3 stars. Level stars = average goons per missile (they go up at 2.5 and 4).
- **Slow motion:** flight 0.3x, explosion from 0.14x to 0.38x. When the meter is empty, flight is 0.75x.
- **New avatar:** add a dictionary to `AvatarDefs.HEROES` (body, colours, turban, beard...), then run `tests/bake.tscn`. Skeleton and animations stay the same.
- **New sculpted model (Meshy or similar):** put the raw file in `assets/incoming/raw/` and follow the steps at the top of `tools/meshy/meshy.gd`. `paint.py` finds the parts along the sculpted creases and paints them, `rig.gd` fits the shared skeleton and clips. New colours for a goon are one line in `paint.py`.
- **Multiplayer later:** `Engine.time_scale` slows everyone, so each object would then need its own time. Explosions already go through one place (`Level.blast`).
- **Renderer:** Mobile (Vulkan), 1920x1080 base. UI sizes are in 1280x720 units (`stretch/scale` 1.5).
- **Language:** all text is English. Strings sit directly in the scripts; there is no translation table yet.

## Look

Mood: sunny, bright, clean cartoon. No characters, assets or logos copied from other games; everything is original or CC0 (font: OFL).

- **Colours:** in the UI, dark purple cards, yellow = main button and rewards, sky blue = systems, red = fire and danger (`scripts/ui/ui.gd`). Goons are always red and purple, so they can be recognised from far away.
- **Toon:** `surface.gdshader` (3-step light, rim) and `outline.gdshader` (inverted hull, `next_pass`). Outlines only on characters and key objects: `node(true)`.
- **Sun shade:** `Level.bake_shade()` works out the ground shade with rays when a level opens and after each explosion, and stores it in a texture. Not LightmapGI, because walls break and are built by code. Real shadows only for moving things, only on High, up to 32 m.
- **Foot shadows:** the flat image from `GroundLight.blob`. Not Decals, because the Mobile renderer allows only 8 decals per mesh and one road has 30+ characters.
- **Places** (`landmarks.gd`, `gate.gd`): Shaniwar Wada, Aga Khan Palace, Shinde Chhatri, Pataleshwar pavilion. Inspiration only, and they never break.
- **One object = one draw call:** `MeshKit` keeps colour and finish (matte / `gloss()` / `lit()`) in the vertices. Target: under 150 draw calls and 100,000 triangles. Run `tests/perf.tscn` before and after adding things.
- **Explosions:** solid balls from `Fx` (`puff.gdshader`), no transparency. Bursts always use `local_coords`, otherwise the first particles appear in the wrong place.
