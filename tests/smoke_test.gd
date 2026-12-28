extends SceneTree

var checks:=0
var failed:=0

func check(result: bool, description: String) -> void:
	checks+=1
	if result:
		print("PASS: "+description)
	else:
		failed+=1
		printerr("FAIL: "+description)

func wait_frames(count: int) -> void:
	for i in count:
		await physics_frame

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene: Node3D=load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await wait_frames(15)
	var car: PlayerCar=scene.car
	check(is_instance_valid(car) and is_instance_valid(scene.hud) and is_instance_valid(scene.camera),"Main game, vehicle, camera and HUD initialize")
	check(scene.track.road_segments.size()>=10 and scene.track.buildings.size()>0,"Training district includes generated roads and buildings")
	var start:=car.global_position
	Input.action_press("drive_accelerate")
	await wait_frames(90)
	Input.action_release("drive_accelerate")
	check(car.speed>8.0 and car.global_position.z<start.z-5.0,"Acceleration drives car forward")
	check(car.gear>0 and car.rpm>850.0 and absf(car.wheel_spinners[0].rotation.x)>0.05,"Driving updates simulated gear, RPM and wheel spin")
	var angle:=car.rotation.y
	Input.action_press("drive_left")
	await wait_frames(20)
	Input.action_release("drive_left")
	check(car.rotation.y>angle+0.1,"Steering turns the vehicle")
	var previous:=car.speed
	Input.action_press("drive_brake")
	await wait_frames(15)
	check(car.speed<previous-2.0,"Brake reduces speed")
	check(car.rear_material.emission_energy_multiplier>1.0,"Braking brightens rear lights")
	await wait_frames(65)
	Input.action_release("drive_brake")
	check(car.speed<0.0,"Brake held while stopped engages reverse")
	scene._reset()
	await wait_frames(3)
	check(absf(car.speed)<0.01 and car.global_position.distance_to(scene.track.spawn)<0.2,"Reset returns to starting position")
	car.global_position=Vector3(0,0.5,scene.track.bounds.position.y+6)
	car.rotation=Vector3.ZERO
	car.speed=25.0
	Input.action_press("drive_accelerate")
	await wait_frames(45)
	Input.action_release("drive_accelerate")
	check(car.global_position.z > scene.track.bounds.position.y,"Boundary collider keeps car inside district")
	scene._reset()
	scene._quality(2)
	check(scene.track.asphalt.normal_enabled and scene.track.asphalt.normal_texture!=null and scene.track.asphalt.roughness_texture!=null,"High tier uses shared normal and roughness maps")
	check(scene.environment.tonemap_mode==Environment.TONE_MAPPER_ACES and scene.environment.fog_enabled and scene.environment.glow_enabled,"High tier configures ACES, dust haze and glow")
	check(scene.contact_shadow.global_position.distance_to(Vector3(car.global_position.x,.071,car.global_position.z))<0.1,"Underbody shadow follows vehicle on flat terrain")
	check(scene.sun.shadow_enabled and scene.camera.far==360.0,"High quality applies shadows and distance")
	scene._quality(0)
	check(not scene.track.asphalt.normal_enabled and not scene.environment.glow_enabled,"Low tier disables road normals and glow")
	check(not scene.sun.shadow_enabled and scene.camera.far==220.0,"Low quality disables shadows and shortens distance")
	scene.hud.active_touches[0]="accelerate"
	scene.hud.active_touches[1]="left"
	scene.hud._update_controls()
	check(car.touch_accel and car.touch_left,"Independent multitouch inputs combine")
	scene.hud.clear_controls()
	check(not car.touch_accel and not car.touch_left,"Touch controls release on focus loss")
	
	check(is_instance_valid(scene.hud.minimap) and scene.hud.minimap.track==scene.track,"Live minimap uses same road data")
	check(scene.track.bounds.size.x>=500 and scene.track.bounds.size.y>=500,"Expanded district covers at least 500 m per side")
	check(scene.track.marks.multimesh.instance_count>0,"Road markings batched into MultiMesh")
	check(scene.track.source=="synthetic","Synthetic test data is labeled correctly")
	check(car.wheel_spinners.size()==4 and car.body_visual.get_child_count()>10,"Original detailed vehicle mesh and four wheel assemblies")
	check(is_instance_valid(car.rear_material),"Brake light material created")
	scene._set_camera(1)
	check(scene.camera_mode==1 and scene.camera.fov==77.0,"Wide chase perspective")
	scene._set_camera(2)
	check(scene.camera_mode==2 and scene.camera.global_position.distance_to(car.global_position)<2.0,"Hood perspective follows vehicle")
	scene._set_camera(0)
	check(scene.camera_mode==0 and scene.camera.global_position.distance_to(car.global_position)>3.0,"Chase perspective restored")
	check(is_instance_valid(scene.hud.rpm_meter) and scene.hud.gear_label.text.contains("N"),"Gear and RPM HUD present")
	check(scene.track.streetlight_count>0,"Batched streetlight geometry present")
	var graph:GameRoadGraph=scene.track.road_graph
	check(graph.astar.get_point_count()>25 and graph.edges.size()>20,"Road graph splits training grid intersections")
	var path:=graph.plan(Vector2(0,40),Vector2(120,-120))
	check(path.size()>=3 and absf(GameRoadGraph.path_length(path)-280.0)<1.0,"Shortest in-game route turns at connected intersections")
	check(absf(GameRoadGraph.path_length(graph.plan(Vector2(0,40),Vector2(0,60)))-20.0)<1.0,"Same-road route uses direct segment")
	var h:DrivingHUD=scene.hud
	h._set_map_open(true)
	await wait_frames(2)
	check(h.map_layer.visible and not car.enabled,"Full map pauses driving")
	var destination:=Vector2(120,-120)
	var map_point:=h.map_display.world_to_map(destination)
	check(h.map_display.map_to_world(map_point).distance_to(destination)<0.1,"Map coordinates convert accurately")
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	event.position=map_point
	h.map_display._gui_input(event)
	check(h.navigator.active and h.navigator.route.size()>1 and h.navigator.remaining>0.0,"Map tap selects and routes to destination")
	h._set_map_open(false)
	check(not h.map_layer.visible and car.enabled,"Closing map resumes driving")
	h.navigator.update(Vector2(0,-40),0.7)
	check(h.navigator.remaining<280.0,"Route recalculates from new car position")
	h.navigator.update(h.navigator.destination,0.7)
	check(h.navigator.arrived and not h.navigator.active and h.navigator.remaining==0.0,"Arrival clears active route")
	h.navigator.clear()
	check(not h.navigator.active and h.navigator.route.is_empty(),"Clear route removes destination line")
	var isolated:=GameRoadGraph.new()
	isolated.build([{"a":Vector2(0,0),"b":Vector2(10,0)},{"a":Vector2(100,100),"b":Vector2(110,100)}],false)
	check(isolated.plan(Vector2(0,0),Vector2(110,100)).is_empty(),"Disconnected roads do not create false routes")
	var t:CityTrack=scene.track
	t.update_stream(Vector2(0,40),true)
	check(t.loaded_chunks.size()>0 and t.loaded_chunks.size()<t.chunk_data.size(),"Low graphics loads nearby subset of city chunks")
	var unload_before:=t.stream_unloads
	var loads_before:=t.stream_loads
	t.update_stream(Vector2(-270,-270),true)
	check(t.stream_unloads>unload_before and t.stream_loads>loads_before,"Driving to distant area unloads and loads chunk nodes")
	t.update_stream(Vector2(0,40),true)
	check(t.loaded_chunks.has(t._cell(Vector2(0,40))),"Returning to spawn restores nearby chunk data")
	print("RESULT: %d/%d checks passed" % [checks-failed,checks])
	quit(1 if failed else 0)

