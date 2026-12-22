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
	check(scene.track.get_child_count()>100,"Training district includes generated roads and buildings")
	var start:=car.global_position
	Input.action_press("drive_accelerate")
	await wait_frames(90)
	Input.action_release("drive_accelerate")
	check(car.speed>8.0 and car.global_position.z<start.z-5.0,"Acceleration drives car forward")
	var angle:=car.rotation.y
	Input.action_press("drive_left")
	await wait_frames(20)
	Input.action_release("drive_left")
	check(car.rotation.y>angle+0.1,"Steering turns the vehicle")
	var previous:=car.speed
	Input.action_press("drive_brake")
	await wait_frames(15)
	check(car.speed<previous-2.0,"Brake reduces speed")
	await wait_frames(65)
	Input.action_release("drive_brake")
	check(car.speed<0.0,"Brake held while stopped engages reverse")
	scene._reset()
	await wait_frames(3)
	check(absf(car.speed)<0.01 and car.global_position.distance_to(TestTrack.SPAWN)<0.2,"Reset returns to starting position")
	car.global_position=Vector3(0,0.5,-108)
	car.rotation=Vector3.ZERO
	car.speed=25.0
	Input.action_press("drive_accelerate")
	await wait_frames(45)
	Input.action_release("drive_accelerate")
	check(car.global_position.z > -114.0,"Boundary collider keeps car inside district")
	scene._reset()
	scene._quality(2)
	check(scene.sun.shadow_enabled and scene.camera.far==360.0,"High quality applies shadows and distance")
	scene._quality(0)
	check(not scene.sun.shadow_enabled and scene.camera.far==220.0,"Low quality disables shadows and shortens distance")
	scene.hud.active_touches[0]="accelerate"
	scene.hud.active_touches[1]="left"
	scene.hud._update_controls()
	check(car.touch_accel and car.touch_left,"Independent multitouch inputs combine")
	scene.hud.clear_controls()
	check(not car.touch_accel and not car.touch_left,"Touch controls release on focus loss")
	print("RESULT: %d/%d checks passed" % [checks-failed,checks])
	quit(1 if failed else 0)
