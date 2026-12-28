class_name AxisRenderPipeline
extends RefCounted

# One shared, tileable texture set; no downloads, per-road texture copies or
# per-frame texture generation. Height derivatives yield tangent-space normals.
const SIZE := 128

static func _height(x: int, y: int) -> float:
	var u := float(posmod(x,SIZE))/SIZE*TAU
	var v := float(posmod(y,SIZE))/SIZE*TAU
	var grain := float(posmod(hash(Vector2i(posmod(x,SIZE),posmod(y,SIZE))),1024))/1023.0
	return .5 + .15*sin(3*u+2*v) + .07*sin(11*u-7*v) + .05*cos(17*v+13*u) + .20*(grain-.5)

static func asphalt_maps() -> Dictionary:
	var diffuse := Image.create(SIZE,SIZE,false,Image.FORMAT_RGB8)
	var rough := Image.create(SIZE,SIZE,false,Image.FORMAT_RGB8)
	var normals := Image.create(SIZE,SIZE,false,Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var h := _height(x,y)
			var r := clampf(.80+(h-.5)*.55,.62,.97)
			var n := Vector3((_height(x-1,y)-_height(x+1,y))*1.8,(_height(x,y+1)-_height(x,y-1))*1.8,1.0).normalized()
			diffuse.set_pixel(x,y,Color(.73+h*.24,.72+h*.24,.69+h*.24))
			rough.set_pixel(x,y,Color(r,r,r))
			normals.set_pixel(x,y,Color(n.x*.5+.5,n.y*.5+.5,n.z*.5+.5))
	diffuse.generate_mipmaps()
	rough.generate_mipmaps()
	normals.generate_mipmaps(true)
	return {"albedo":ImageTexture.create_from_image(diffuse),"roughness":ImageTexture.create_from_image(rough),"normal":ImageTexture.create_from_image(normals)}

static func configure_asphalt(mat: StandardMaterial3D) -> void:
	var maps := asphalt_maps()
	mat.albedo_texture=maps.albedo
	mat.roughness_texture=maps.roughness
	mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.roughness=1.0
	mat.normal_texture=maps.normal
	mat.normal_scale=.4
	mat.uv1_triplanar=true
	mat.uv1_world_triplanar=true
	mat.uv1_scale=Vector3(.65,.65,.65)

static func road_quality(mat: StandardMaterial3D, level: int) -> void:
	mat.normal_enabled=level>0
	mat.normal_scale=.65 if level==2 else .35

# A feathered, inexpensive underbody contact-shadow approximation. The
# current map has a flat ground plane. Replace the constant surface height
# with ground sampling when elevation/bridges are introduced.
static func contact_shadow() -> MeshInstance3D:
	var img := Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var p := Vector2((float(x)+.5)/32.0-1.0,(float(y)+.5)/32.0-1.0)
			var opacity := 1.0-smoothstep(.18,.98,p.length())
			img.set_pixel(x,y,Color(.08,.065,.05,opacity*.50))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture=ImageTexture.create_from_image(img)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	var mesh := PlaneMesh.new()
	mesh.size=Vector2(2.8,5.2)
	var instance:=MeshInstance3D.new()
	instance.name="VehicleContactShadow"
	instance.mesh=mesh
	instance.material_override=mat
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance

static func environment_quality(env: Environment, sun: DirectionalLight3D, level: int) -> void:
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=1.0
	env.ambient_light_energy=.64
	env.fog_enabled=true
	env.fog_light_color=Color("#d1bd9d")
	env.fog_density=[.0015,.0022,.0028][level]
	env.fog_sky_affect=.15
	env.glow_enabled=level==2
	env.glow_intensity=.25
	# Keep higher-cost native SSAO and all Forward+-specific effects out of
	# the baseline until measured on a real device.
	sun.shadow_enabled=level>0
	sun.shadow_blur=1.5 if level==2 else .8
	sun.directional_shadow_max_distance=[50.0,90.0,130.0][level]
