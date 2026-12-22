extends Node3D

var track: CityTrack
var car: PlayerCar
var camera: Camera3D
var hud: DrivingHUD
var sun: DirectionalLight3D
var engine_audio: AudioStreamPlayer
var audio_playback: AudioStreamGeneratorPlayback
var phase:=0.0
var audio_enabled:=true

func _ready() -> void:
	var world:=WorldEnvironment.new()
	var environment:=Environment.new()
	environment.background_mode=Environment.BG_SKY
	var sky:=Sky.new()
	var mat:=ProceduralSkyMaterial.new()
	mat.sky_top_color=Color("#4e89bd")
	mat.sky_horizon_color=Color("#d6c9a4")
	mat.ground_horizon_color=Color("#c1b58f")
	mat.ground_bottom_color=Color("#73775b")
	sky.sky_material=mat
	environment.sky=sky
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#f2e8d8")
	environment.ambient_light_energy=0.85
	world.environment=environment
	add_child(world)
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-52,-28,0)
	sun.light_energy=1.12
	sun.shadow_enabled=false
	add_child(sun)
	track=CityTrack.new()
	track.name="CityDistrict"
	add_child(track)
	car=PlayerCar.new()
	car.name="PlayerCar"
	car.position=track.spawn
	car.spawn_position=track.spawn
	car.spawn_yaw=track.spawn_yaw
	car.rotation.y=track.spawn_yaw
	add_child(car)
	camera=Camera3D.new()
	camera.fov=70
	camera.far=300
	add_child(camera)
	camera.current=true
	_update_camera(1.0)
	hud=DrivingHUD.new()
	hud.car=car
	hud.track=track
	add_child(hud)
	car.speed_changed.connect(hud.update_speed)
	hud.reset_requested.connect(_reset)
	hud.quality_requested.connect(_quality)
	hud.sound_requested.connect(func(enabled): audio_enabled=enabled)
	_quality(0)
	if DisplayServer.get_name()!="headless":
		engine_audio=AudioStreamPlayer.new()
		var stream:=AudioStreamGenerator.new()
		stream.mix_rate=22050
		stream.buffer_length=0.15
		engine_audio.stream=stream
		engine_audio.volume_db=-17.0
		add_child(engine_audio)
		engine_audio.play()
		audio_playback=engine_audio.get_stream_playback()

func _process(delta: float) -> void:
	if not is_instance_valid(car): return
	_update_camera(1.0-exp(-delta*6.5))
	if audio_playback:
		var frequency:=45.0+absf(car.speed)*3.0
		var frames:=audio_playback.get_frames_available()
		for i in frames:
			phase=fmod(phase+TAU*frequency/22050.0,TAU)
			var sample: float=(sin(phase)*0.26+sin(phase*2.0)*0.10+sin(phase*3.0)*0.04) if audio_enabled else 0.0
			audio_playback.push_frame(Vector2(sample,sample))

func _update_camera(weight: float) -> void:
	var desired:=car.global_position+car.global_transform.basis*Vector3(0,3.4,7.4)
	var target:=car.global_position+Vector3(0,0.8,0)+(-car.global_transform.basis.z)*3.7
	# Avoid placing the chase camera behind a solid building.
	var ray:=PhysicsRayQueryParameters3D.create(target,desired)
	ray.exclude=[car.get_rid()]
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		desired=hit.position+hit.normal*0.3
	camera.global_position=camera.global_position.lerp(desired,weight)
	if camera.global_position.distance_to(target)>0.05:
		camera.look_at(target,Vector3.UP)

func _quality(level: int) -> void:
	sun.shadow_enabled=level>0
	get_viewport().msaa_3d=Viewport.MSAA_2X if level==2 else Viewport.MSAA_DISABLED
	camera.far=[220.0,280.0,360.0][level]

func _reset() -> void:
	car.reset_car()
	_update_camera(1.0)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(hud):
		hud.clear_controls()
