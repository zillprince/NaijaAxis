# NaijaAxis v0.4.1 — Cinematic Rendering Foundation

Android-first original 3D driving prototype. This release retains the exact
Abuja sample, original sedan and three cameras from v0.3.0. It adds an
interactive full-screen game map, tap-to-select road destinations, a highlighted
route on the map and minimap, distance, recalculation when the vehicle moves,
arrival detection and clear route. A MAP button temporarily pauses the car.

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

## Streaming
128 m spatial chunks hold descriptors for road meshes and buildings, including
building colliders. Nearby chunks are instantiated, distant nodes are freed
with a one-cell hysteresis margin, and quality settings vary viewing radius.
The entire routing graph, ground, boundaries, road markings and batched
streetlights remain globally available. No device performance measurements
have been made. This is chunk load/unload rather than a professional
asynchronous streaming or terrain LOD system.

## Map data
The repository's maps/city.json is the fictional fixture for repeatable tests.
maps/abuja.json is the exact map from v0.2.0 and v0.3.0: 485 road segments and
229 building records (about 0.78 square km). CI copies it to maps/city.json
before export. Some buildings are filtered to avoid overlap. The terrain and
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

## Next
Continue the staged rendering standard alongside AI traffic and signals, then
vehicle garage, customization and game progression.

