# NaijaAxis Milestone 1 — reproducible Abuja tile pipeline

**Scope:** a drivable 3 km × 3 km central Abuja test area in Godot 4
(Android), not a surveyed city, racing mission, or photorealistic recreation.
This milestone intentionally stops at the drivable area.

## 1. Data and attribution

- Centre: latitude 9.068475, longitude 7.46365 (central Abuja/Wuse area).
- OSM requested bbox (west,south,east,north): 7.450,9.055,7.4773,9.08195.
- 3,001 × 3,000 m approximate extract, clipped to an exact 3,000 × 3,000 m
  local grid; 12 × 12 tiles of 250 m, named tile_XX_ZZ.glb.
- Snapshot retrieved 2026-12-30; pinned `maps/source/abuja.osm.gz`.
  This is a geometry-only OSM derivative extract: ways and relevant nodes/tags,
  no user-account metadata. Original extract was obtained from the OSM map API.
- OSM data © OpenStreetMap contributors, ODbL:
  https://www.openstreetmap.org/copyright
  The geometry-only source extract and generated manifest are available as
  reusable data under ODbL. The original game code is separate.
- The OSM sample represents mapped geometry, not live road conditions or
  a legal navigation product. Private/no access ways and tunnels are filtered.
  Bridges are flattened; no multi-level interchanges. Building multipolygon
  relations/holes are not supported in this first pass. Heights are from
  height tags where numeric, then levels × 3.2 m, then 6.4 m placeholder.
  Missing or invalid simple polygons are skipped and counted.
- Terrain is flat, because the extract has no DEM. No real slopes, curbs,
  road banking or drainage. No turn restrictions or traffic simulation.

## 2. Repeatable build (Python 3.10+; no GIS/Blender dependencies)

From the repository root:
```sh
python3 tools/osm_tiles.py --osm maps/source/abuja.osm.gz
python3 tools/verify_tiles.py maps/tiles
godot --headless --editor --import --quit
godot --headless --script res://tests/milestone1_test.gd
```

For a new OSM XML extract, provide `--osm /path/to/map.osm` (or .osm.gz).
The default centre is the above; pass --lat/--lon for other 3 km extracts.
Optional explicit refresh: `python3 tools/fetch_abuja.py --output maps/source/abuja.osm.gz`.
Use `--osm downloaded.osm` to pin a downloaded extract without fetching.
Do not use a live network in the normal build; commit the refreshed data
intentionally and note the date and changed geography. Reproducibility here
means identical GLBs/manifest given identical XML and tool version.

Build output: maps/tiles/manifest.json plus 144 .glb files. Local coordinates
are X east, Y up, Z south; each mesh has X/Z in [0,250] relative to its tile
origin. Manifest preserves road names, original way IDs, centerlines,
building footprint polygons, origins, geometry counts and input SHA-256.
For each segment, widen and clip its road ribbon to intersecting tile bounds;
build flat terrain quads; triangulate concave building roofs and clip them,
extrude wall segments, batch into per-tile mesh categories. Markings are
illustrative. Surface normals and materials are embedded, no external textures.
Generated tiles are ignored in Git and produced by the Android CI workflow.

## 3. Blender manual steps (optional, zero required)

The generator creates valid GLB directly, so **no Blender editing is required**
for Milestone 1. If inspecting/repairing a tile:
1. Blender 4: File → Import → glTF 2.0, select the applicable tile GLB.
2. Verify terrain, road, building and marking objects; units are metres;
   Blender's Z-up import is automatically converted from glTF Y-up.
3. For a manual asset repair, edit geometry in place, preserve origin/scale,
   retain the names Terrain, Roads, Buildings and Markings; do not translate
   across tile seams. Recalculate outward normals (Edit Mode, select all,
   Shift+N), inspect adjoining edges, and triangulate modified faces.
4. Export glTF 2.0, format GLB, apply modifiers, Y-up default; use the exact
   original filename. Re-run the geometry verifier and Godot import/tests.
   Manual changes are not reproducible unless encoded in the source/tool
   or a separately versioned patch; a rerun overwrites manual edits.
5. Avoid high-poly assets, extra textures or many separate objects in this
   milestone. No terrain sculpting or landmark authoring is needed.

## 4. Godot runtime

When the generated manifest exists, the game uses TiledCityTrack; the old
training fixture remains available for regression tests without that manifest.
At spawn/reset, a 3x3 ring of tiles is loaded synchronously. Normal driving
queues new neighbours by distance, one GLB load per frame; old ring is
released when the new ring is ready. The car's floor is the tile's
flat static box, not overlapping road ribbons. Buildings have static
triangle collision meshes. Low/medium use a 3x3 ring, high uses 5x5;
temporary transitions can exceed steady-state counts. All road names and
routing data stay in memory while visuals/colliders stream independently.
The minimap uses a tile spatial index and batched lines, and the HUD
shows the nearest named street, live FPS and loaded tiles.

Android Compatibility renderer, ARMv7/ARM64 development APK.
No internet permission required. Run with Android export templates and SDK/JDK
as described in the root README, or use the GitHub Actions build.

## 5. Acceptance and performance test

- Run the Python verifier on all 144 GLBs; check bounds, normals, binary
  contents and counts. Run twice with the same input and compare hashes.
- Godot headless tests check real map initialization, names, geometry,
  building/terrain collisions, acceleration/brake, crossing a real tile seam,
  load/unload, reset, and preset ring sizes.
- On a physical mid-range Android phone: install debug APK (uninstall old
  debug build if signature differs), turn off internet, choose LOW, drive
  for at least 10 minutes; steer, brake, reset, cross tiles (tile count
  changes), open/close map, change camera and toggle graphics. Record FPS
  after warm-up, visible hitches and device heat. Repeat MEDIUM if stable.
- Target 30+ FPS with stable frame pacing in LOW, not claimed from headless
  results. GPU render time, shader behaviour, thermal throttling and latency
  need actual hardware measurement. Per-tile GLB loads are synchronous
  (one per frame), not fully asynchronous; profile and refine if they hitch.
- The map is a simplified open-world test: leave the boundary guards in place,
  and stop development after the drivable test area. No traffic, missions,
  vehicles beyond the test car, or advanced photorealistic effects in scope.
