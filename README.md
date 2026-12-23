# NaijaAxis v0.3.0 — Vehicle & Camera Alpha

An Android-first offline 3D driving prototype. This development release retains
the verified Abuja urban sample and adds an original shaped sedan, animated
wheels, emissive brake lights, simulated gear/RPM, smoother arcade handling,
acceleration-dependent body pitch and steering roll, three camera views,
procedural road/building surface variation and batched streetlight geometry.

## Play
Use WASD/arrow keys (or mobile touch controls). Hold brake while stopped for
reverse; R resets. Tap CAM to cycle Chase, Wide and Hood. Tap the minimap to
switch local/full-area display. Graphics and sound settings remain available.
Engine audio is synthesized and responds to simulated RPM. Streetlights are
decorative daytime geometry, not a complete night-lighting simulation.
Physics is arcade CharacterBody3D handling with visual weight transfer, not
a true four-wheel suspension or rigid-body vehicle simulation.

## Map data
The repository's maps/city.json is the fictional 600 m training fixture for
repeatable gameplay tests. maps/abuja.json is the exact verified map extracted
from the v0.2.0 APK, containing 485 road segments and 229 building records
(approximately 0.78 square km). CI copies it to maps/city.json before exporting;
no network access is required by the game or for map generation in this build.
Some building records are filtered to prevent road overlap. This is a flat,
simplified city sample, not a full or photorealistic recreation or navigation tool.

OSM data © OpenStreetMap contributors, ODbL: https://www.openstreetmap.org/copyright.
The previous source extract and processed data are available in the v0.2.0
map-data artifact: https://github.com/zillprince/NaijaAxis/actions/runs/51200819696/artifacts/17607493767
Processed data is also stored in the repository under maps/abuja.json.
The converter is tools/city_data.py. Original game code and art are independent
of the OSM data.

## Android build and tests
Install Godot 4.8 and matching Android export templates, Android SDK and JDK 17.
Run Godot import and tests on the fictional fixture:
  godot --headless --editor --import --quit
  godot --headless --script res://tests/smoke_test.gd
Then copy maps/abuja.json to maps/city.json for gameplay and run city_test.gd.
GitHub Actions builds a debug APK, ARMv7 and ARM64. Debug signing can differ
between runs, so a previous development APK may require uninstall/reinstall.
No physical device benchmark or graphical inspection is claimed.

## Next milestone
Map chunk streaming, GPS routing and route display; improve city detail,
vehicle garage, traffic and gameplay progression in subsequent versions.
