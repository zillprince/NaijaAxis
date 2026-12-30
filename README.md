# NaijaAxis v0.5.0 — Milestone 1: Drivable Abuja tiles

Android-first original 3D driving prototype. This release expands the old
Abuja sample to a generated 3 km square tiled world, retaining the original
sedan, three cameras, full-screen gameplay map, route selection, recalculation,
arrival detection and reset. The MAP button temporarily pauses the car.

## Milestone 1
A 3 x 3 km central Abuja OSM extract, 144 250 m GLB tiles, extruded footprints,
flat terrain, local road names, and tile streaming around the test car.
Reproduce the complete area offline with:
```sh
python3 tools/osm_tiles.py --osm maps/source/abuja.osm.gz
python3 tools/verify_tiles.py maps/tiles
godot --headless --editor --import --quit
godot --headless --script res://tests/milestone1_test.gd
```
See [Milestone 1 pipeline and device test](docs/MILESTONE_1.md) for source
attribution, Blender workflow, limitations, and the 30 FPS acceptance target.
The sections below describe the preserved legacy test/render foundation.

## Rendering foundation
Shared procedural asphalt albedo, roughness and normal maps, soft underbody shadow,
ACES setting, dust haze, vehicle clearcoat/rim material and high-tier glow. These
are the first steps, not a photorealistic city. See [the rendering standard](docs/RENDERING_PIPELINE.md).

## Play
Drive with WASD/arrow keys or the mobile controls; hold brake while stopped for
reverse. R resets. CAM cycles Chase, Wide and Hood. Tap MAP, select a road,
and tap BACK TO DRIVING. CLEAR ROUTE removes the highlighted route. Tap the
small minimap to switch local/full-area views. Routing is entirely offline.

The road graph uses the simplified game's network, not real traffic rules,
one-way restrictions, legal navigation or actual road conditions. The full map
is for gameplay only. It reports unavailable paths across disconnected roads.

## Legacy test fixture streaming
128 m spatial chunks hold descriptors for road meshes and buildings, including
building colliders. Nearby chunks are instantiated, distant nodes are freed
with a one-cell hysteresis margin, and quality settings vary viewing radius.
The entire routing graph, ground, boundaries, road markings and batched
streetlights remain globally available. No device performance measurements
have been made. This is chunk load/unload rather than a professional
asynchronous streaming or terrain LOD system.

## Legacy map data
The repository's maps/city.json is the fictional fixture for repeatable tests.
maps/abuja.json is the exact map from v0.2.0 and v0.3.0: 485 road segments and
229 building records (about 0.78 square km). CI copies it to maps/city.json
for regression testing before generating the new tiles. Some buildings are filtered to avoid overlap. The terrain and
building volumes are simplified rather than a realistic reconstruction.

OSM data © OpenStreetMap contributors, ODbL: https://www.openstreetmap.org/copyright.
The source extract and processed data are in the v0.2.0 map-data artifact:
https://github.com/zillprince/NaijaAxis/actions/runs/51200819696/artifacts/17607493767
Processed data also appears in maps/abuja.json. Converter: tools/city_data.py.
Game code and original art are independent of OSM data.

## Build and tests
Install Godot 4.8, matching Android export templates, SDK and JDK 17.
Run:
  godot --headless --editor --import --quit
  godot --headless --script res://tests/smoke_test.gd
Then copy maps/abuja.json to maps/city.json and run city_test.gd.
GitHub Actions exports a development APK (ARMv7 and ARM64). Debug signing
may differ from previous runs, so uninstalling an earlier test APK may be
necessary. No graphical inspection or physical Android benchmark is claimed.

## Scope stop
Milestone 1 stops at the drivable tiled area. No traffic, missions, or new game progression.


