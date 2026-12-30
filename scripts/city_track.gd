class_name CityTrack
extends Node3D

var roads:Array=[]
var buildings:Array=[]
var bounds:=Rect2(-300,-300,600,600)
var spawn:=Vector3(0,0.12,40)
var spawn_yaw:=0.0
var city_name:="Training district"
var source:="synthetic"
var asphalt:=TrackArt.material(Color("#343b40"))
var green:=TrackArt.material(Color("#8a9360"))
var line:=TrackArt.material(Color("#e8ddba"))
var curb:=TrackArt.material(Color("#c5bca7"))
var roof:=TrackArt.material(Color("#54605f"))
var glass:=TrackArt.material(Color("#526b75"))
var building_mats:Array[StandardMaterial3D]=[]
var road_segments:Array=[]
var marks:MultiMeshInstance3D
var streetlight_count:=0
var road_graph:=GameRoadGraph.new()
# Chunk descriptors stay in memory; the nearby 3D meshes/colliders are built
# and distant nodes freed. The entire map graph remains available offline.
const CHUNK_SIZE:=128.0
var chunk_data:Dictionary={}
var loaded_chunks:Dictionary={}
var chunk_radius:=2
var active_cell:=Vector2i(999999,999999)
var stream_clock:=0.0
var stream_loads:=0
var stream_unloads:=0

func _ready()->void:
	var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://maps/city.json"))
	assert(parsed is Dictionary,"City JSON missing")
	var data:Dictionary=parsed
	city_name=str(data.name)
	source=str(data.source)
	var b:Array=data.bounds
	bounds=Rect2(float(b[0]),float(b[1]),float(b[2])-float(b[0]),float(b[3])-float(b[1]))
	var s:Array=data.spawn
	spawn=Vector3(float(s[0]),0.12,float(s[1]))
	spawn_yaw=float(s[2])
	roads=data.roads
	buildings=data.buildings
	for c in ["#c0ac8a","#d4c7ae","#b9c6ba","#b2a59b","#e0d9c5"]:
		building_mats.append(TrackArt.material(Color(c)))
	TrackArt.box(self,Vector3(bounds.get_center().x,-0.475,bounds.get_center().y),Vector3(bounds.size.x+5,1,bounds.size.y+5),green,true)
	var mark_transforms:Array[Transform3D]=[]
	var pole_transforms:Array[Transform3D]=[]
	var lamp_transforms:Array[Transform3D]=[]
	var light_cells:Dictionary={}
	AxisRenderPipeline.configure_asphalt(asphalt)
	for mat in building_mats:
		mat.albedo_texture=_surface_texture(Color("#eee5d7"),0.055)
	for road in roads:
		var pts:Array=road.points
		var width:=float(road.width)
		for i in range(pts.size()-1):
			var a:=Vector2(float(pts[i][0]),float(pts[i][1]))
			var b2:=Vector2(float(pts[i+1][0]),float(pts[i+1][1]))
			if a.distance_to(b2)<0.3:continue
			road_segments.append({"a":a,"b":b2,"name":str(road.name),"width":width})
			var direction:Vector2=(b2-a).normalized()
			var yaw:=atan2(direction.x,direction.y)
			var pieces:=maxi(1,ceili(a.distance_to(b2)/70.0))
			for part in pieces:
				var p0:=a.lerp(b2,float(part)/pieces)
				var p1:=a.lerp(b2,float(part+1)/pieces)
				var center:Vector2=(p0+p1)*0.5
				_add_descriptor(center,{"kind":"road","at":Vector3(center.x,.035,center.y),"size":Vector3(width,.05,p0.distance_to(p1)+width*.5),"yaw":yaw})
			if width>=7 and a.distance_to(b2)>=26:
				for k in range(16,int(a.distance_to(b2))-10,42):
					var edge:=a+direction*float(k)+Vector2(-direction.y,direction.x)*(width*0.5+1.5)
					var cell:=Vector2i(floori(edge.x/24),floori(edge.y/24))
					if light_cells.has(cell):continue
					light_cells[cell]=true
					if bounds.has_point(edge):
						pole_transforms.append(Transform3D(Basis.IDENTITY,Vector3(edge.x,2.45,edge.y)))
						lamp_transforms.append(Transform3D(Basis(Vector3.UP,yaw),Vector3(edge.x,4.95,edge.y)))
			if width>=6:
				for j in range(4,int(a.distance_to(b2))-4,9):
					var at:=a+direction*float(j)
					mark_transforms.append(Transform3D(Basis(Vector3.UP,yaw),Vector3(at.x,0.069,at.y)))
	# One batched mesh for all dash markings.
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	var dash:=BoxMesh.new()
	dash.size=Vector3(0.13,0.015,2.8)
	mm.mesh=dash
	mm.instance_count=mark_transforms.size()
	for i in mark_transforms.size():mm.set_instance_transform(i,mark_transforms[i])
	marks=MultiMeshInstance3D.new()
	marks.multimesh=mm
	marks.material_override=line
	add_child(marks)
	var pole_mesh:=CylinderMesh.new()
	pole_mesh.top_radius=.065
	pole_mesh.bottom_radius=.10
	pole_mesh.height=4.9
	pole_mesh.radial_segments=6
	var lamp_mesh:=BoxMesh.new()
	lamp_mesh.size=Vector3(.9,.14,.25)
	_batch(pole_mesh,TrackArt.material(Color("#343f46")) ,pole_transforms)
	_batch(lamp_mesh,TrackArt.material(Color("#d4d9cd"),.1,.4),lamp_transforms)
	streetlight_count=pole_transforms.size()
	# Simplified blocks, reject boxes that would cover a road or the spawn.
	for i in mini(buildings.size(),260):
		var d:Dictionary=buildings[i]
		var at:=Vector2(float(d.x),float(d.z))
		var w:=float(d.w)
		var depth:=float(d.d)
		var h:=float(d.h)
		if at.distance_to(Vector2(spawn.x,spawn.z))<25 or _near_road(at,Vector2(w,depth).length()*0.5):continue
		_add_descriptor(at,{"kind":"building","x":at.x,"z":at.y,"w":w,"d":depth,"h":h,"mat":i%building_mats.size()})
	road_graph.build(road_segments,source=="synthetic")
	update_stream(Vector2(spawn.x,spawn.z),true)
	var c:=bounds.get_center()
	var lo:=bounds.position
	var hi:=bounds.end
	for x in [lo.x,hi.x]:
		TrackArt.box(self,Vector3(x,0.6,c.y),Vector3(1,1.2,bounds.size.y+1),curb,true)
	for z in [lo.y,hi.y]:
		TrackArt.box(self,Vector3(c.x,0.6,z),Vector3(bounds.size.x+1,1.2,1),curb,true)

func _near_road(at:Vector2,radius:float)->bool:
	for s in road_segments:
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at,s.a,s.b))<radius+float(s.width)*0.5+1:return true
	return false

func visible_road_segments(_rect:Rect2)->Array:
	return road_segments

func nearest_road(at:Vector2)->String:
	var best:=18.0
	var name_found:=""
	for s in road_segments:
		var d:=at.distance_to(Geometry2D.get_closest_point_to_segment(at,s.a,s.b))
		if d<best:
			best=d
			name_found=str(s.name)
	return name_found

func _batch(mesh:Mesh,mat:Material,transforms:Array[Transform3D])->void:
	if transforms.is_empty():return
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=transforms.size()
	for i in transforms.size():mm.set_instance_transform(i,transforms[i])
	var inst:=MultiMeshInstance3D.new()
	inst.multimesh=mm
	inst.material_override=mat
	add_child(inst)

func _surface_texture(base:Color,strength:float)->ImageTexture:
	var img:=Image.create(64,64,false,Image.FORMAT_RGB8)
	var rng:=RandomNumberGenerator.new()
	rng.seed=842
	for y in 64:
		for x in 64:
			img.set_pixel(x,y,base.darkened(rng.randf()*strength))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _cell(at:Vector2)->Vector2i:
	return Vector2i(floori(at.x/CHUNK_SIZE),floori(at.y/CHUNK_SIZE))

func _add_descriptor(at:Vector2,data:Dictionary)->void:
	var key:=_cell(at)
	if not chunk_data.has(key):chunk_data[key]=[]
	chunk_data[key].append(data)

func set_stream_quality(level:int,position:Vector2)->void:
	AxisRenderPipeline.road_quality(asphalt,level)
	chunk_radius=[2,3,4][clampi(level,0,2)]
	update_stream(position,true)

func stream_tick(position:Vector2,delta:float)->void:
	stream_clock+=delta
	if stream_clock>=0.15:
		stream_clock=0.0
		update_stream(position)

func update_stream(position:Vector2,force:bool=false)->void:
	var cell:=_cell(position)
	if active_cell==cell and not force:return
	active_cell=cell
	for key in loaded_chunks.keys():
		if maxi(absi(key.x-cell.x),absi(key.y-cell.y))>chunk_radius+(0 if force else 1):
			var old:Node3D=loaded_chunks[key]
			remove_child(old)
			old.queue_free()
			loaded_chunks.erase(key)
			stream_unloads+=1
	for key in chunk_data:
		if maxi(absi(key.x-cell.x),absi(key.y-cell.y))<=chunk_radius and not loaded_chunks.has(key):
			_load_chunk(key)

func _load_chunk(key:Vector2i)->void:
	var group:=Node3D.new()
	group.name="Chunk_%d_%d" % [key.x,key.y]
	add_child(group)
	loaded_chunks[key]=group
	stream_loads+=1
	for item in chunk_data[key]:
		if item.kind=="road":
			var mesh:=TrackArt.box(group,item.at,item.size,asphalt)
			mesh.rotation.y=item.yaw
		else:
			var x:=float(item.x)
			var z:=float(item.z)
			var h:=float(item.h)
			var w:=float(item.w)
			var d:=float(item.d)
			TrackArt.box(group,Vector3(x,h*.5,z),Vector3(w,h,d),building_mats[int(item.mat)],true)
			TrackArt.box(group,Vector3(x,h+.12,z),Vector3(w+.25,.24,d+.25),roof)
			for floor in range(1,mini(6,int(h/3.0))):
				TrackArt.box(group,Vector3(x,float(floor)*2.8,z-d*.5-.03),Vector3(w*.78,.7,.05),glass)


