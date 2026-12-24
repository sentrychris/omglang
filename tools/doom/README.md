# OMG-DOOM: Neon Citadel

A complete, 100% pure-OMG first-person 3D textured raycaster shooter with dynamic colored lighting, recessed sliding blast doors, Z-buffered billboard sprites, animated first-person weapons, real-time 22.05 kHz stereo synth-metal audio, a DOOM-style beveled HUD, and a live toggleable minimap.

Zero external libraries, zero C compiler required: `omg --build` compiles the entire game, window driver, and sound synthesizer directly into a single standalone native executable on Linux and Windows x86-64.

## Build & Run

From the repository root:

```sh
# Linux x86-64 (native machine code, zero external tools)
bin/omg --build tools/doom/omgdoom.omg omgdoom
./omgdoom
```

```powershell
# Windows x86-64 (native machine code, zero external tools)
bin\omg.exe --build tools\doom\omgdoom.omg omgdoom.exe
.\omgdoom.exe
```

### CLI Options

| Flag | Description |
| ---- | ----------- |
| `--level N` | Start directly on Level `1` (`E1M1: Iron Courtyard`), `2` (`E1M2: Crimson Foundry`), or `3` (`E1M3: Neon Citadel`) |
| `--mute` | Launch with background synth-metal music muted (SFX remain active; press `N` in-game to toggle) |
| `--bench N` | Run `N` headless frames (simulation + 3D rendering + 22.05 kHz stereo audio) and print FPS & score |
| `--screenshot <out.ppm>` | Render a `320x200` frame, upscale cleanly 2x to `640x400` binary `P6` PPM, and exit |
| `--fire` | With `--screenshot`, fire the Hellfire Shotgun so muzzle flash and dynamic lighting are captured |
| `--step K` | With `--screenshot`, advance `K` simulation ticks before rendering |

Examples:

```sh
./omgdoom --level 3
./omgdoom --bench 180
./omgdoom --screenshot shot.ppm --level 1 --fire --step 12
```

> **Note:** Running through the bytecode interpreter (`bin/omg tools/doom/omgdoom.omg`) works too, but interactive play is intended with a native `--build` executable (which exceeds **1,000+ FPS** headless on x86-64).

## Controls

| Input | Action |
| ----- | ------ |
| `W` / `Up`, `S` / `Down` | Move forward / backward |
| `A` / `D` | Strafe left / right |
| `Left` / `Right` (or `Q`, or horizontal mouse drag) | Turn left / right |
| `Space` / Left Mouse Button / `Z` | Fire weapon |
| `E` / `F` / `Enter` | Open doors / activate Exit Portal |
| `1` / `2` / `3` (or Mouse Wheel) | Switch weapon (1: Plasma Katana, 2: Pulse Pistol, 3: Hellfire Shotgun) |
| `M` | Toggle top-right minimap |
| `N` | Toggle E1M1-inspired cyber-metal music |
| `R` | Restart level / replay after death or victory |
| `Esc` | Quit |

## Testing

```sh
bin/omg --build tools/doom/omgdoom_test.omg omgdoom_test && ./omgdoom_test
tests/run.sh apps       # the same, plus the command line; CI runs this
```

Keep `_test` in the program's name: `omgdoom.omg` starts the game when it finds itself running under any other name.

## Architecture

| File | Responsibility |
| ---- | -------------- |
| `omgdoom.omg` | 320x200 3D textured raycaster (`Renderer`), pure-integer SWAR & dynamic-lit rasterizer kernels, recessed sliding blast door DDA intersection, Z-buffered sprites, 2x weapon viewmodel, beveled HUD, minimap, PPM screenshot writer, and native `window_*` / `audio_*` driver |
| `world.omg` | OOP entity hierarchy (`Entity`, `Prop`, `Pickup`, `Projectile`, `Enemy`, `Imp`, `CyberDrone`, `OniBoss`), sliding `Door`, `Weapon` arsenal, `Player` collision & hitscan combat, and 3 handcrafted 20x20 levels |
| `textures.omg` | Procedural 64x64 wall/floor/door/portal/ceiling textures, 23 pixel-art 32x32 sprites, 8 first-person 80x56 weapon frames, and a 5x7 bitmap font renderer |
| `omgdoom_test.omg` | Headless test suite for everything that needs no window: maps, doors, movement, combat, pickups, level flow, art, renderer, synth, and seeded random play |
| `audio.omg` | Fixed-point 22.05 kHz stereo synth-metal sequencer (`AudioEngine`) and 12-voice procedural SFX synthesizer (shotgun, pistol, katana, hit, die, door, pickup, hurt, portal, fireball) |

### Rendering & Performance Highlights

- **Pure-Integer Hot Rasterizer Kernels**: Wall columns, mirrored floor/ceiling scanlines, and sprite columns are isolated in top-level integer-only procs using 16.16 fixed-point texture stepping and 1-line SWAR RGB shading (`((((c & 0xFF00FF) * k) >> 8) & 0xFF00FF) | ...`), allowing OMG's x86-64 backend to emit tight unboxed Int machine code.
- **Zero-Overdraw Symmetric Floor & Ceiling Casting**: Walls render first and record symmetric half-heights per column (`wall_half[x]`), allowing the mirrored floor/ceiling caster to skip occluded horizon rows and wall-covered pixels with zero seam gaps.
- **Recessed Sliding Blast Doors**: DDA rays intersect each door's recessed mid-tile plane; open portions (`hit_u < door.open_amt`) pass seamlessly into the room beyond while closed door leaves slide cleanly into the wall jamb.
- **Dynamic Colored Lighting**: Flickering amber torches, pulsing gold keycards, cyan-emerald exit portals, and warm shotgun muzzle flashes are evaluated per wall column and per floor/ceiling row using flattened level light arrays for smooth illumination with minimal overhead.
