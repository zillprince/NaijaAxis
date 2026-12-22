# NaijaAxis v0.1.0 — Foundation Build

An original mobile-first offline 3D driving prototype from the design brief.
The fictional 228 m x 228 m training district is **not** an accurate map of Abuja.
No real manufacturer logos, maps, music, or externally sourced game assets are used.

## Run it on a PC
1. Install Godot 4.8 (standard build).
2. Extract the zip, open Godot Project Manager, select Import, and select project.godot.
3. Press F6 from the main scene or F5 from anywhere to run.
4. WASD / arrow keys: accelerate, steer, brake/reverse. R resets the vehicle.
   The touchscreen controls also accept mouse clicks. On a phone, use two fingers
   to drive and steer simultaneously. Graphics and Sound buttons toggle their settings.

## Build an Android debug APK
The project has an Android export preset (ARM64 and ARMv7), but Android SDK and
matching Godot export templates must be installed.
1. In Godot, install matching export templates through Editor > Manage Export Templates.
2. Install OpenJDK 17 and the Android SDK, including command-line tools and build-tools.
3. Configure Android SDK and Java SDK paths in Godot Editor Settings > Export > Android.
4. Open Project > Export, choose Android, and export a debug APK.
   Use debug signing for development only. Preserve a dedicated signing key before
   distributing production versions or planning updates.

An optional GitHub Actions workflow is in .github/workflows/android.yml.
To use it, create a repository, upload the *contents* of this folder (including
.github), push to main, and find Build Android foundation in the Actions tab.
Upon a successful run, download the APK from the artifact. This workflow is
provided for the next build environment; it has not been executed here.

## Architecture
- scripts/main.gd: scene orchestration, chase camera, quality and synthetic engine audio.
- scripts/car.gd: arcade vehicle movement; acceleration, braking, reverse, steering, and collisions.
- scripts/test_track.gd: original procedurally generated test district, colliders and spawn.
- scripts/art.gd: reusable mesh construction and materials.
- scripts/hud.gd: responsive HUD, two-finger input and focus-loss handling.
- tests/smoke_test.gd: headless integration checks.
- export_presets.cfg: Android debug export configuration.

This foundation deliberately uses an arcade CharacterBody3D controller, not a
full suspension / traction simulator. It has basic geometric 3D assets,
lightweight generated engine audio and a small free-driving test map.

## Verify
Run from the project root:
```sh
godot --headless --editor --import --quit
godot --headless --script res://tests/smoke_test.gd
```
The included test report records the development run. No graphical or physical
Android device benchmark has been performed yet.

## Next milestone: v0.2.0
Implement the offline OSM-to-city asset pipeline using properly licensed map data,
build a small recognizable Abuja test zone, and add a road graph and minimap.
Improve car geometry and handling after physical phone testing.
