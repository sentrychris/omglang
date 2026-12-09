# OMG-Craft: *Sakura Highlands*

A 100% pure-OMG, zero-dependency, hardware-accelerated 3D OpenGL voxel sandbox built exclusively with OMG's self-hosted toolchain, standard library (`std/ffi`, `std/math`, `std/path`, `std/str`), built-in Windows system DLLs (`opengl32.dll`, `user32.dll`, `gdi32.dll`, `kernel32.dll`), and native audio streaming (`audio_open` / `audio_write`).

Explore a hand-crafted & procedural **64 × 40 × 64** Japanese alpine sanctuary featuring:
- A central turquoise highland lake with sandy coves and a cascading snow-mountain waterfall
- A lakeside **3-Tier Japanese Pagoda** with upturned slate eaves and hanging amber lanterns
- An iconic **Vermilion Torii Gate** standing in shallow water with flanking stone *tōrō* lanterns
- An arched honey-timber drum footbridge and winding stone garden paths
- A **Floating Sky Sanctuary Island** crowned by an Aqua Crystal Spire and sky-waterfall
- Lush **Sakura cherry-blossom groves**, alpine pine ridges, drifting volumetric 3D clouds, and **80 swirling 3D sakura petals**
- **4 dynamic Times of Day** (*Golden Sunrise*, *Crystal Noon*, *Sakura Sunset*, *Lantern Night*) with live baked 4-corner Ambient Occlusion, multi-source 3D point lighting, atmospheric sky dome, crescent moon, starfield, and horizon fog
- Live procedural **22.05 kHz Japanese D Hirajoshi Koto**, ambient temple pad, sakura wind-chimes, and voxel mining/placing/bell SFX

---

## Quick Start

Run directly on the OMG bytecode VM (Windows x86-64):

```powershell
# Launch live interactive 3D OpenGL window (960x540 @ 60 FPS + Japanese Koto audio)
bin\omg.exe tools\omgcraft\omgcraft.omg
```

Compile to a blazing-fast standalone native Windows x86-64 executable (no C compiler or external SDK required):

```powershell
bin\omg.exe --build tools\omgcraft\omgcraft.omg omgcraft.exe
.\omgcraft.exe
```

### Headless HD 3D Screenshots (`--screenshot`)

Render any scenic camera preset and time-of-day offscreen via OpenGL DIB contexts with zero window popup:

```powershell
# Sakura Sunset panoramic overlook with HUD
bin\omg.exe tools\omgcraft\omgcraft.omg --screenshot vista_sunset.ppm --view vista --time sunset --width 960 --height 540 --hud

# Golden Sunrise framed through the Vermilion Torii Gate
bin\omg.exe tools\omgcraft\omgcraft.omg --screenshot torii_sunrise.ppm --view torii --time sunrise

# Lantern Night glowing lakeside pagoda & crescent moon
bin\omg.exe tools\omgcraft\omgcraft.omg --screenshot night_lanterns.ppm --view night --time night

# Crystal Noon sweeping aerial valley overview
bin\omg.exe tools\omgcraft\omgcraft.omg --screenshot aerial_noon.ppm --view aerial --time noon
```

### Benchmarks & Unit Tests

```powershell
# Run full engine benchmark (world gen, 16-chunk AO mesher, 1000 DDA raycasts, 10x HD OpenGL frames, audio DSP)
bin\omg.exe tools\omgcraft\omgcraft.omg --bench

# Run the complete unit & OpenGL render test suite
bin\omg.exe --test tools\omgcraft
```

---

## Interactive Controls

| Input | Action |
| ----- | ------ |
| `W` `A` `S` `D` | Move horizontally |
| `Space` / `Shift` (or `C`) | Ascend / Descend (Fly mode) or Jump / Swim (Walk mode) |
| Mouse Drag / Arrow Keys | Rotate camera look (yaw & clamped pitch) |
| Left Click | Mine targeted voxel (spawns 18 tumbling 3D debris shards + crunch SFX) |
| Right Click | Place selected hotbar block on targeted face (lanterns dynamically relight!) |
| `1` – `7` | Select hotbar block: Grass, Stone, Cedar Wood, Sakura Blossom, Shrine Vermilion, Amber Lantern, Aqua Crystal |
| `T` | Cycle Time of Day (*Golden Sunrise* → *Crystal Noon* → *Sakura Sunset* → *Lantern Night*) + temple bell chime |
| `V` | Cycle scenic camera presets (`vista` → `torii` → `night` → `aerial`) |
| `F` | Toggle **Fly** mode and **Walk + Gravity + AABB Voxel Collision** mode |
| `M` | Mute / Unmute procedural Japanese Koto ambient soundtrack & SFX |
| `R` | Return camera to opening *Sakura Highlands* vista |
| `Esc` | Quit cleanly |

---

## 5-Module Pure-OMG Architecture

| Module | Responsibility |
| ------ | -------------- |
| [`omgcraft.omg`](omgcraft.omg) | Main 3D sandbox engine (`Engine`, `Player`), 4 atmospheric `TIME_PROFILES`, 16-chunk render pipeline, interactive 60 FPS Win32/OpenGL loop, `--screenshot` offscreen renderer, and `--bench` harness |
| [`world.omg`](world.omg) | 64 × 40 × 64 chunked voxel volume (`163,840` voxels), procedural & hand-crafted *Sakura Highlands* landmarks, Dial-bucketed multi-source 3D point-light propagation (`0..15`), dirty-chunk border/light tracking, and exact Amanatides-Woo 3D DDA voxel raycasting |
| [`mesher.omg`](mesher.omg) | Hidden-face culled chunk mesher (`ChunkMesh`, `build_chunk_mesh`) with 4-corner Minecraft-style baked Ambient Occlusion, smooth anisotropy-free diagonal flip, volumetric 3D clouds (`build_cloud_mesh`), and zero-copy `ffi.Buffer` `ParticleSystem` (80 tumbling sakura petals + 60 dynamic break shards) |
| [`gl_platform.omg`](gl_platform.omg) | Pure-OMG OpenGL 1.1 + WGL + Win32 FFI bindings (`GL`, `Win32GLWindow`, `OffscreenGL`), perspective/camera/fog math, 3D elevation-aware atmospheric sky dome with glowing sun, crescent moon & starfield, vertex-array mesh submission, selection wireframe, and 2D glassmorphic HUD |
| [`audio.omg`](audio.omg) | Fixed-point 22.05 kHz procedural audio engine (`SakuraSynth`): 4-voice D Hirajoshi Koto arpeggiator, breathing shrine pad, high sakura *fūrin* wind-chimes, 2-tap mountain-shrine delay reverb, and 8-voice voxel SFX pool (`play_mine`, `play_place`, `play_step`, `play_time_chime`) |
| [`omgcraft_test.omg`](omgcraft_test.omg) | Comprehensive `omg --test` unit & offscreen OpenGL render verification suite |
