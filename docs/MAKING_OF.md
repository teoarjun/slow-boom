# How Slow-Boom was made

The honest record, for anyone who comes here from the video. Times and prompts come from the Claude Code session logs and the Git history.

## In short

- **Idea, direction and feedback:** a human, [teoarjun](https://github.com/teoarjun).
- **Code:** written by Claude. The logs show no hand-written game code.
- **Result:** a playable prototype made in one evening. It is not a finished or store-ready game.

## AI used

| AI | What it did |
|---|---|
| **Claude Opus 5.5**, through **Claude Code** in the terminal | All GDScript and shaders, levels, menus, sounds made by code, automated tests, builds, Git commits, and these documents |
| **Muse** | Used by the creator outside Claude Code. Those sessions are not in the logs behind this page, so its exact part is not described here |

## Tools used

| Tool | For |
|---|---|
| Godot 4.8 | Game engine, GDScript, Mobile (Vulkan) renderer |
| Jolt | Physics, built into Godot |
| Quaternius *Ultimate Modular Men* and *Women* (CC0) | Base character models and animations, recoloured and changed by code |
| Baloo 2 (SIL OFL) | Font |
| Git, Git LFS, GitHub | Versions and large files |
| The PC | Ubuntu, Intel i5-7400, 8 GB RAM, NVIDIA GT 730: an old, weak machine |

Buildings, vehicles, landmarks, props, missile and effects are not downloaded models. The code builds them when the game starts.

## Time

All times are Indian time (IST).

| When | What | Start to finish | Claude actively working |
|---|---|---|---|
| 17 Dec, 16:39 to 18:03 | First playable version, tests, GitHub setup | 1 h 24 min | about 50 min |
| 17 Dec, 18:11 to 21:58 | Two redesigns, real characters, phone controls, Android build | 3 h 46 min | about 1 h 50 min |
| 18 Dec, 00:16 to 00:40 | Unreal Engine 5 document and exported assets | 24 min | about 15 min |
| 18 Dec, from 00:55 | Game and documents changed from Hindi to English, this page written | not counted | not counted |

"Actively working" is an estimate: log time without gaps longer than 5 minutes. Not included, because it was not recorded: planning before the first prompt, and time spent in Muse.

The first prompt asked for a "2-week prototype". The first playable version was committed about 43 minutes later.

## What happened

1. **First version.** Playable, but built from simple shapes.
2. **"Very unprofessional & childish."** That was the creator's reaction to the first look, so the art was redone as a dark, rainy evening scene.
3. **A realistic heroine was tried.** It did not fit the rest of the game, and was dropped.
4. **Phone-first cartoon redesign.** The long brief below set the final look: daylight, outlines, free rigged characters, eight steps with one commit each. The pictures in [`screenshots/`](../screenshots) were taken after each step, when the game was still in Hindi.
5. **English version.** The game was first made in Hindi. All its text is now English.

## The prompts

Unedited, spelling mistakes included. Only the link to a private planning document was removed. Prompts about other things (PC setup, GitHub login) are left out.

**1. First build** (17 Dec, 16:39)

```text
Create a new private GitHub repo teoarjun/slow-boom, then build a 2-week Godot 4 prototype of the slow-motion missile game in it, and test it on this Linux machine as you go.

Plan: shooter game Doc parts 8 and 9, [private link removed]
1. Single-player first, multiplayer later.
2. Third-person camera, full character seen from back and front; avatars swappable later (one shared skeleton).
3. Core: fire a missile, camera follows it, time slows, player steers it; cars and buildings break in slow motion and take out nearby goons; more goons per missile = more stars.
4. Story: short intro (criminals attacked the airport), player moves through Pune-like streets with an on-screen timer and many goons; final fight at a fictional airport (not the real name) with a bomb and hostages.
5. Stylised cartoon look, bright colours.
6. Same Godot version as on the MacBook later used for iOS builds; Git LFS for big assets.

Reply in Hindi.
```

**2. While it worked** (16:41 and 17:05)

```text
Godot is already installed on this Linux machine and set up properly. Read the plan Doc carefully (parts 8 and 9), and keep working until the prototype actually runs here. If something blocks you that only Arjun can fix, stop and state the blocker clearly in one short message.
```
```text
I have added 2 reference screenshots how the game & characters look alike in slow-boom/reference
```

**3. First redesign** (18:11 to 18:18)

```text
you did not create the UI inspired from AI [Image #1]
This current Game UI seems very unprofessional & childish
```
```text
for locations, take AI inspirations from [Image #2]
```
```text
make sure the UI quality is really good & close to the references I have added
```

Image 1 was a realistic picture of a blonde woman holding a hologram. Image 2 was an image search for famous places in Pune. They are third-party pictures, so they are not in this repo.

**4. The heroine** (19:59)

```text
can you make current charater from slow-boom/reference/current.png to like her slow-boom/reference/Screenshot From 2026-12-17 17-03-36.png ?
exactly like her
```

**5. The phone-first brief** (20:36)

<details>
<summary>Show the full brief</summary>

```text
My Godot 4 project is a third-person missile shooter (character seen from behind, slow-motion missiles, Indian street setting with Hindi signboards and a hologram effect). Target platform is PHONE FIRST (Android + iOS), PC later.

Current problems (see my screenshot):
- Game renders at a tiny resolution (around 522x427), so everything looks pixelated and blurry
- Jagged edges everywhere, no anti-aliasing
- Broken, blocky real-time shadows
- Dark, muddy night lighting
- Stiff, lifeless character built from simple shapes
- Mixed art style (half realistic, half cartoon)

GOAL: Visual quality at least similar to Subway Surfers / Temple Run: bright, saturated, clean stylized cartoon look, one consistent art style, smooth 60 FPS on a mid-range Android phone. Keep my Indian street theme, Hindi signboards and hologram idea. Do NOT copy any Subway Surfers or Temple Run characters, assets or logos; everything must be original or CC0.

1. Resolution and anti-aliasing (do this first)
   - Use the Mobile renderer.
   - Base window size 1920x1080 landscape, stretch mode canvas_items, aspect expand, so it fills any phone screen at native resolution.
   - scaling_3d_scale = 1.0 by default (0.75 only in the Low preset).
   - MSAA 3D = 4x. Textures imported with mipmaps, anisotropic filtering on, VRAM compression (ETC2/ASTC).

2. Lighting (bright daytime or golden hour, no dark night)
   - Bright gradient sky, strong ambient light, saturated colors, mild glow/bloom, Filmic or ACES tonemapping with exposure tuned so the scene is bright.
   - Bake static lighting and shadows for buildings and props with LightmapGI.
   - Characters and moving objects get a soft blob shadow (Decal under the feet) instead of expensive real-time shadows. At most one DirectionalLight3D shadow with a short shadow distance, if it still holds 60 FPS.
   - No SDFGI, SSAO, SSR or volumetric fog (too heavy for phones).

3. Stylized materials
   - Write a toon spatial shader: 2–3 step light ramp, rim light, saturated base colors.
   - Black outline on characters and key props using an inverted-hull next_pass material (cull_front, slightly scaled along normals).
   - Use a small shared color palette / gradient texture atlas so all objects match the same style. No photo-realistic textures mixed in.

4. Characters
   - Replace the current character with a stylized, rigged CC0 character (e.g. Quaternius Ultimate Animated Characters or Kenney), with cartoon proportions (slightly bigger head, expressive pose).
   - AnimationTree with idle, run, jump, shoot, hit, with smooth blending. Keep the existing controller logic.
   - Keep the structure ready for customizable avatars later (swappable meshes/materials).

5. Environment
   - Rebuild the street with a modular, colorful building kit in the same toon style. Keep Hindi signboards (Label3D or textures, with a proper Devanagari font) and add Indian street props (auto-rickshaw, stalls, lamps) in the same style.
   - Use MultiMeshInstance3D for repeated props, visibility ranges (LOD) and occlusion culling.

6. Missiles and VFX
   - Bright, cartoon-style missile with emissive glow, smoke trail and a chunky stylized explosion with a short light flash. Keep particle counts low for phones.
   - Slow motion via Engine.time_scale with smooth ease in/out.
   - Keep the hologram effect but make it clean and sharp (no pixelation).

7. Camera
   - Smooth third-person follow camera, FOV about 65–70, slight lag and small shake on explosions.

8. Performance budget (must hold on a mid-range Android phone)
   - 60 FPS target, under about 150 draw calls, about 100k triangles on screen, textures 1024 px max.
   - Add Low / Medium / High quality presets selectable in settings, and an on-screen FPS counter in debug builds.

9. Assets
   - If you cannot download files from the internet, give me an exact list of files with links and the folder path for each, then wait until I add them.

10. How to work
   - Before writing any code, list the planned changes as a numbered list and ask me yes/no to proceed.
   - Do the work in small steps in this order: 1 → 2 → 3 → 4 → 5 → 6 → 7 → 8, and commit to git after each step.
   - After each step, take a 1920x1080 screenshot, save it in a screenshots/ folder, and tell me what changed and the current FPS.
```

</details>

**6. Go** (21:08)

```text
go ahead with this plan , also run the game in mobile screen resolution so I can see
```
```text
commit &  push all
```

**7. Unreal Engine 5** (18 Dec, 00:16)

```text
i want to make this exact game in Unreal Engine 5 also, create a full document along with assets & publish into github. 
Make sure to add full requirement
```

**8. English and this page** (00:55)

```text
remove hindi from the code like readme & mention reality oif the game, tool used, AI used claude & Muse, prompt used, time used etc. so I can share in youtube video
```
```text
from both repo
```

## What works

- Three missions from start to finish, with an intro and result screens
- Five heroes on one shared skeleton
- Steerable missile, slow motion, chain explosions, breaking buildings
- Keyboard, mouse, gamepad and on-screen touch controls
- An automated test that plays the game: 29 of 29 checks pass on the English version

## What is not done or not proven

- **No test on a real phone.** The goal was 60 fps on a mid-range phone; nobody has measured it.
- **Slow on the development PC.** On 17 December its GT 730 reached about 10 fps on High and 24 on Low.
- **Over the triangle target on High:** about 161,000 against a target of 100,000.
- **No iPhone build yet.** The steps are written down but untested.
- **Difficulty and fun are not proven.** The test is a script; no full human playthrough is recorded.
- **No music, voice, pause menu or multiplayer.**
- **The Unreal version is not playable.** It is a requirements document, exported assets and level data, and the files have not been opened in Unreal yet.
