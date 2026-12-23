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
var wheel_spinners:Array[Node3D]=[]
var rear_material:StandardMaterial3D
var velocity_planar:=Vector3.ZERO
var gear:=0
var rpm:=850.0
var throttle:=false
var braking:=false
var reverse_hold:=0.0

func _ready() -> void:
	var collision:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(1.82,0.92,4.0)
	collision.shape=shape
	collision.position=Vector3(0,0.46,0)
	add_child(collision)
	body_visual=Node3D.new()
	add_child(body_visual)
	var model:=CarModel.build(body_visual)
	body_visual=model.shell
	wheel_meshes.assign(model.wheels)
	wheel_spinners.assign(model.spinners)
	rear_material=model.rear_material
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
	throttle=accelerate and not brake
	braking=brake
	var old_speed:=speed
	if throttle:
		reverse_hold=0.0
		speed=move_toward(speed,MAX_SPEED,lerpf(8.3,3.0,clampf(absf(speed)/MAX_SPEED,0.0,1.0))*delta)
	elif brake:
		if speed>0.15:
			speed=move_toward(speed,0.0,19.0*delta)
			reverse_hold=0.0
		else:
			reverse_hold+=delta
			if reverse_hold>0.16:speed=move_toward(speed,-8.0,4.8*delta)
	else:
		reverse_hold=0.0
		speed=move_toward(speed,0.0,(2.6+absf(speed)*0.028)*delta)
	var target:=float(left)-float(right)
	steering=move_toward(steering,target,delta*(4.0 if target!=0 else 5.5))
	var factor:=clampf(absf(speed)/7.0,0.0,1.0)
	rotation.y+=steering*factor*signf(speed)*delta*lerpf(1.4,0.58,absf(speed)/MAX_SPEED)
	var forward:Vector3=-transform.basis.z
	var target_velocity:=forward*speed
	velocity_planar=velocity_planar.lerp(target_velocity,1.0-exp(-delta*(14.0 if braking else 10.0)))
	velocity.x=velocity_planar.x
	velocity.z=velocity_planar.z
	velocity.y-=20.0*delta
	move_and_slide()
	if is_on_wall():
		speed*=0.30
		velocity_planar=Vector3(velocity.x,0,velocity.z)*0.35
	for i in wheel_meshes.size():
		wheel_meshes[i].rotation.y=steering*0.42 if i%2==0 else 0.0
		wheel_spinners[i].rotate_x(-speed*delta/0.34)
	body_visual.rotation.z=lerpf(body_visual.rotation.z,-steering*factor*0.065,delta*6.0)
	body_visual.rotation.x=lerpf(body_visual.rotation.x,clampf((speed-old_speed)/maxf(delta,0.001)*0.004,-0.075,0.045),delta*6.0)
	gear=-1 if speed < -0.15 else (0 if absf(speed)<0.15 else mini(5,1+int(absf(speed)/6.1)))
	var band:=fmod(absf(speed),6.1)/6.1
	var target_rpm:=850.0+band*3200.0+(900.0 if throttle else 0.0)
	rpm=lerpf(rpm,target_rpm,1.0-exp(-delta*4.0))
	rear_material.emission_energy_multiplier=1.8 if braking else .25
	speed_changed.emit(absf(speed)*3.6)
	if global_position.y < -4.0:
		reset_car()

func reset_car() -> void:
	global_position=spawn_position
	rotation=Vector3(0,spawn_yaw,0)
	velocity=Vector3.ZERO
	speed=0.0
	steering=0.0
	velocity_planar=Vector3.ZERO
	reverse_hold=0.0
	gear=0
	rpm=850.0
	if is_instance_valid(body_visual):body_visual.rotation=Vector3.ZERO
