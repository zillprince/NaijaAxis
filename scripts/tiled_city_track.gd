class_name TiledCityTrack
extends CityTrack

const TILE_DIR := "res://maps/tiles/"
const TILE_SIZE := 250.0
var pending: Array[Vector2i]=[]
var road_cells: Dictionary={}
var triangle_count:=0
var max_loaded_tiles:=0

func _ready()->void:
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(TILE_DIR+"manifest.json"))
	var b:Array=data.bounds
	bounds=Rect2(float(b[0]),float(b[1]),float(b[2])-float(b[0]),float(b[3])-float(b[1]))
	city_name=str(data.name)
	source=str(data.source)
	var s:Array=data.spawn
	spawn=Vector3(float(s[0]),.12,float(s[1]))
	spawn_yaw=float(s[2])
	roads=data.roads
	buildings=data.buildings
	for record in data.tiles:
		var key:=Vector2i(int(record.x),int(record.z))
		chunk_data[key]=record
		triangle_count+=int(record.triangles)
	for road in roads:
		var a:=Vector2(float(road.points[0][0]),float(road.points[0][1]))
		var p:=Vector2(float(road.points[1][0]),float(road.points[1][1]))
		if a.distance_to(p)<.1:continue
		var segment:Dictionary={"a":a,"b":p,"name":str(road.name),"width":float(road.width)}
		var index:=road_segments.size()
		road_segments.append(segment)
		var lo:=_cell(Vector2(minf(a.x,p.x),minf(a.y,p.y)))
		var hi:=_cell(Vector2(maxf(a.x,p.x),maxf(a.y,p.y)))
		for x in range(lo.x,hi.x+1):
			for z in range(lo.y,hi.y+1):
				var key:=Vector2i(x,z)
				if not road_cells.has(key):road_cells[key]=[]
				road_cells[key].append(index)
	AxisRenderPipeline.configure_asphalt(asphalt)
	AxisRenderPipeline.road_quality(asphalt,0)
	road_graph.build(road_segments,false)
	chunk_radius=1
	update_stream(Vector2(spawn.x,spawn.z),true)
	var lo:=bounds.position
	var hi:=bounds.end
	var c:=bounds.get_center()
	for x in [lo.x,hi.x]:
		TrackArt.box(self,Vector3(x,.6,c.y),Vector3(1,1.2,bounds.size.y+1),curb,true)
	for z in [lo.y,hi.y]:
		TrackArt.box(self,Vector3(c.x,.6,z),Vector3(bounds.size.x+1,1.2,1),curb,true)

func _cell(at:Vector2)->Vector2i:
	var local:=at-bounds.position
	return Vector2i(floori(local.x/TILE_SIZE),floori(local.y/TILE_SIZE))

func visible_road_segments(rect:Rect2)->Array:
	var lo:=_cell(rect.position)
	var hi:=_cell(rect.end)
	var found:Dictionary={}
	var result:Array=[]
	# Clamp to the actual grid (a zoomed view may include the world edge).
	for x in range(maxi(0,lo.x),mini(11,hi.x)+1):
		for z in range(maxi(0,lo.y),mini(11,hi.y)+1):
			for index in road_cells.get(Vector2i(x,z),[]):
				if found.has(index):continue
				found[index]=true
				result.append(road_segments[index])
	return result

func nearest_road(at:Vector2)->String:
	var best:=18.0
	var label:=""
	for s in visible_road_segments(Rect2(at-Vector2(20,20),Vector2(40,40))):
		var distance:=at.distance_to(Geometry2D.get_closest_point_to_segment(at,s.a,s.b))
		if distance<best:
			best=distance
			label=str(s.name)
	return label

func set_stream_quality(level:int,position:Vector2)->void:
	AxisRenderPipeline.road_quality(asphalt,level)
	chunk_radius=2 if level==2 else 1
	update_stream(position,true)

func update_stream(position:Vector2,force:bool=false)->void:
	var cell:=_cell(position)
	if active_cell==cell and not force:return
	active_cell=cell
	pending.clear()
	for key in chunk_data:
		if maxi(absi(key.x-cell.x),absi(key.y-cell.y))<=chunk_radius and not loaded_chunks.has(key):
			pending.append(key)
	pending.sort_custom(func(a:Vector2i,b:Vector2i):return a.distance_squared_to(cell)<b.distance_squared_to(cell))
	if force:
		while not pending.is_empty():_load_chunk(pending.pop_front())
		_unload_distant()
	elif pending.is_empty():
		_unload_distant()
	# Otherwise stream_tick installs one tile per frame before unloading.

func stream_tick(position:Vector2,delta:float)->void:
	stream_clock+=delta
	if stream_clock>=.10:
		stream_clock=0.0
		update_stream(position)
	if not pending.is_empty():
		_load_chunk(pending.pop_front())
		if pending.is_empty():_unload_distant()

func _unload_distant()->void:
	for key in loaded_chunks.keys():
		if maxi(absi(key.x-active_cell.x),absi(key.y-active_cell.y))<=chunk_radius:continue
		var old:Node3D=loaded_chunks[key]
		remove_child(old)
		old.queue_free()
		loaded_chunks.erase(key)
		stream_unloads+=1

func _load_chunk(key:Vector2i)->void:
	if loaded_chunks.has(key):return
	var record:Dictionary=chunk_data[key]
	var packed:=ResourceLoader.load(TILE_DIR+str(record.file),"PackedScene") as PackedScene
	if packed==null:
		push_error("Missing GLB tile: "+str(record.file))
		return
	var group:=Node3D.new()
	group.name="Tile_%02d_%02d" % [key.x,key.y]
	group.position=Vector3(float(record.origin[0]),0,float(record.origin[1]))
	add_child(group)
	var visual:=packed.instantiate() as Node3D
	group.add_child(visual)
	for child in visual.find_children("*","MeshInstance3D",true,false):
		var mesh_instance:=child as MeshInstance3D
		if String(mesh_instance.name).begins_with("Roads"):
			mesh_instance.material_override=asphalt
		elif String(mesh_instance.name).begins_with("Buildings"):
			mesh_instance.create_trimesh_collision()
	# Flat per-tile floor; road overlay at .06 is visual. No duplicate
	# collision triangles from overlapping road ribbons or seams.
	var ground:=StaticBody3D.new()
	ground.name="TerrainCollision"
	var collider:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(TILE_SIZE,1.0,TILE_SIZE)
	collider.shape=box
	ground.position=Vector3(TILE_SIZE*.5,-.475,TILE_SIZE*.5)
	ground.add_child(collider)
	group.add_child(ground)
	loaded_chunks[key]=group
	stream_loads+=1
	max_loaded_tiles=maxi(max_loaded_tiles,loaded_chunks.size())
