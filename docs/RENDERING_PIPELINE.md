# NaijaAxis — photorealistic Abuja development standard

## Art direction and master brief
Create an authentic, original Abuja open-world driving environment with realistic
scale, high-fidelity road materials, physically coherent lighting, grounded
vehicles, dusty atmospheric depth, subtle water effects and cinematic color.
Use procedural noise, normal and roughness maps for weathered asphalt; soft
directional shadows and ambient occlusion to ground vehicles; volumetric fog
for dust; subsurface scattering or appropriate cloth transmission for flags;
planar reflections in road puddles; water caustics near bodies of water;
restrained emissive bloom; Fresnel-driven vehicle edge reflections; ACES
tone mapping. This is the target, not a claim that every effect is implemented.

## Renderer profiles
The Android shipping baseline remains OpenGL Compatibility. Maintain an
offline playable low preset, a balanced medium preset and higher detail high
preset. Add a separate Vulkan/Forward+ cinematic build once supported devices
can sustain the workload. Do not silently force a renderer upgrade. Keep
the exact gameplay graph, OSM attribution, physics, map and streaming behavior
independent of render quality.

| Feature | v0.4.1 baseline | Later cinematic target |
|---|---|---|
| Asphalt | Shared procedural albedo, roughness and normal textures; world-space tiling; normals medium/high | Scan-quality PBR asphalt, patches, cracks, tire marks, curbs and wear decals |
| Grounding | Feathered underbody shadow all tiers, directional shadow medium/high | Tested soft shadows, baked AO, native SSAO/contact shadows where supported |
| Atmosphere | Distance fog and warm dust palette | Local volumetric fog, dust lighting, altitude and weather transitions |
| Flags | Not yet present | Original cloth mesh, wind simulation, transmission/SSS where supported |
| Puddles | Not yet present | Wetness masks, localized planar reflection cameras with clip planes and update budgets; cheaper probes or cubemaps elsewhere |
| Water | Not yet present | Shore geometry, animated caustic shader, depth-dependent color and Fresnel |
| Lights | Original emissive lamps, restrained glow high | Calibrated HDR emissive materials, exposure-aware bloom |
| Vehicle | Clearcoat and subtle rim material parameters, procedural body | Original high-poly authored meshes, baked detail, PBR paint and calibrated environment reflections |
| Color | ACES environment setting, dust palette | HDR exposure calibration and ACES output validation |

Renderer feature support differs substantially; Compatibility has conventional
fog and tonemapping, but not native volumetric fog, SSR or SSS. See:
https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html
Planar reflections are distinct from SSR and require additional scene rendering.
Roughness changes how light scatters, not tire grip; driving friction needs
its own authored road-surface metadata and physics.

## Asset and world production workflow
1. Expand verified map coverage incrementally. Use legal, attributed
   geodata as the geometry scaffold, not as believable finished art.
2. Create or license reference-driven Abuja assets: buildings/facades,
   vegetation, street furniture, signs, curbs, landmarks, terrain and water.
   Preserve source/rights metadata. Do not imply surveyed accuracy.
3. Author PBR sets: sRGB albedo, linear roughness/metalness/AO, tangent normals;
   tile seamlessly, validate scale, bake mipmaps, compress to mobile formats.
   Use shared materials, atlases, instancing, occlusion and mesh LODs.
4. Establish daylight reference: sky/environment reflection, physically plausible
   sun direction, shadow bias, car-to-ground contact, dust/horizon color.
   Add local fog, cloth, water and wetness only where scene context warrants.
5. Add advanced effects independently, with fallback materials and explicit
   renderer capability checks; never let an unsupported effect break startup.
6. Capture the same reference camera poses on every tier (road-level close-up,
   wheel contact, distant horizon, vehicle reflection, wet street, water edge).
   Compare under daylight, cloudy/dusty and evening lighting before accepting.
7. Run headless gameplay tests and export; test on physical Android devices.
   Headless checks do not validate rendered appearance, GPU performance or
   shader compilation on Android.

## Performance and acceptance gates (targets, not measured results)
- Low: sustained 30 FPS target on older devices, including Samsung Galaxy S9;
  prioritize controls, visibility, battery and thermal behavior over effects.
- Medium: 30 FPS target with directional shadows and road normals.
- High: 30–60 FPS target depending on hardware; measure before enabling by default.
- Cinematic: separate supported renderer/hardware configuration; profile
  planar reflections, fog and post effects one by one, not all at once.
- Check cold launch offline, frame times, peak memory, 15-minute thermal run,
  resets, all camera modes, chunk transitions and route overlay readability.
- Visually reject floating wheels, shadow z-fighting, repeated texture seams,
  clipping/popping, excessive bloom, crushed shadows and washed-out road lines.
- Capture real screenshots/profiling records before using “photorealistic”
  to describe a released APK.

The first rendering slice (v0.4.1) intentionally keeps the existing simplified
Abuja district and original sedan. Photorealistic city scale and assets
remain a multi-stage production goal.
