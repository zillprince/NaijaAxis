class_name PlayerCar
extends CharacterBody3D

signal speed_changed(kmh: float)
const MAX_SPEED := 30.0
var speed := 0.0
var spawn_position:=Vector3(0,0.12,40)
var spawn_yaw:=0.0
var touch_accel := false
var touch_brake := false
var touch_left := false
var touch_right := false
var enabled := true
var wheel_meshes: Array[Node3D] = []
var body_visual: Node3D
var steering := 0.0

func _ready() -> void:
	var collision:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(1.82,0.92,4.0)
	collision.shape=shape
	collision.position=Vector3(0,0.46,0)
	add_child(collision)
	body_visual=Node3D.new()
	add_child(body_visual)
	var paint:=TrackArt.material(Color("#b42c35"),0.45,0.32)
	var tire:=TrackArt.material(Color("#191e22"))
	var trim:=TrackArt.material(Color("#182b36"),0.2,0.28)
	var metal:=TrackArt.material(Color("#d4d5d6"),0.7,0.22)
	TrackArt.box(body_visual,Vector3(0,0.55,0),Vector3(1.8,0.55,4.0),paint)
	TrackArt.box(body_visual,Vector3(0,0.89,0.16),Vector3(1.64,0.37,2.06),trim)
	TrackArt.box(body_visual,Vector3(0,1.12,0.18),Vector3(1.53,0.15,1.77),paint)
	TrackArt.box(body_visual,Vector3(0,0.42,1.99),Vector3(1.76,0.19,0.09),trim)
	TrackArt.box(body_visual,Vector3(0,0.42,-1.99),Vector3(1.76,0.19,0.09),trim)
	for x in [-0.65,0.65]:
		TrackArt.box(body_visual,Vector3(x,0.72,-2.015),Vector3(0.39,0.13,0.05),TrackArt.material(Color("#fff1c9")))
		TrackArt.box(body_visual,Vector3(x,0.70,2.015),Vector3(0.39,0.12,0.05),TrackArt.material(Color("#ef3934")))
	for x in [-0.86,0.86]:
		for z in [-1.28,1.28]:
			var pivot := Node3D.new()
			pivot.position=Vector3(x,0.32,z)
			body_visual.add_child(pivot)
			var wheel:=TrackArt.cylinder(pivot,Vector3.ZERO,0.32,0.28,tire,16)
			wheel.rotation.z=PI/2
			var hub:=TrackArt.cylinder(pivot,Vector3(sign(x)*0.145,0,0),0.21,0.025,metal,12)
			hub.rotation.z=PI/2
			wheel_meshes.append(pivot)
	floor_snap_length=0.6

func _physics_process(delta: float) -> void:
	if not enabled:
		return
	if Input.is_action_just_pressed("drive_reset"):
		reset_car()
	var accelerate:=touch_accel or Input.is_action_pressed("drive_accelerate")
	var brake:=touch_brake or Input.is_action_pressed("drive_brake")
	var left:=touch_left or Input.is_action_pressed("drive_left")
	var right:=touch_right or Input.is_action_pressed("drive_right")
	if accelerate and not brake:
		speed=move_toward(speed,MAX_SPEED,7.8*delta)
	elif brake:
		speed=move_toward(speed,-8.0, (18.0 if speed>0.0 else 4.0)*delta)
	else:
		speed=move_toward(speed,0.0,3.1*delta)
	var target:=float(left)-float(right)
	steering=move_toward(steering,target,delta*5.0)
	var factor:=clampf(absf(speed)/7.0,0.0,1.0)
	rotation.y+=steering*factor*signf(speed)*delta*lerpf(1.35,0.64,absf(speed)/MAX_SPEED)
	var forward: Vector3=-transform.basis.z
	velocity.x=forward.x*speed
	velocity.z=forward.z*speed
	velocity.y-=20.0*delta
	move_and_slide()
	if is_on_wall():
		speed *= 0.36
	for i in wheel_meshes.size():
		wheel_meshes[i].rotation.y=steering*0.34 if i%2==0 else 0.0
	body_visual.rotation.z=lerpf(body_visual.rotation.z,-steering*factor*0.038,delta*7.0)
	speed_changed.emit(absf(speed)*3.6)
	if global_position.y < -4.0:
		reset_car()

func reset_car() -> void:
	global_position=spawn_position
	rotation=Vector3(0,spawn_yaw,0)
	velocity=Vector3.ZERO
	speed=0.0
	steering=0.0
