extends SceneTree

var checks:=0
var failed:=0
func check(ok:bool,description:String)->void:
	checks+=1
	if ok:print("PASS: "+description)
	else:
		failed+=1
		printerr("FAIL: "+description)
func frames(n:int)->void:
	for i in n:await physics_frame
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var scene:Node3D=load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await frames(12)
	var track:=scene.track as TiledCityTrack
	check(is_instance_valid(track),"GLB tile track selected")
	if track==null:
		quit(1)
		return
	var car:PlayerCar=scene.car
	check(track.bounds.size==Vector2(3000,3000) and track.chunk_data.size()==144,"3 km square divided into 144 tiles")
	check(track.source=="OpenStreetMap" and track.road_segments.size()>1000 and track.buildings.size()>500,"Real OSM roads and building footprints")
	check(track.loaded_chunks.size()==9,"Initial 3x3 tile ring only")
	check(track.road_graph.astar.get_point_count()>1000,"Game road graph populated")
	var named:=false
	for s in track.road_segments:
		if not str(s.name).is_empty() and track.nearest_road((s.a+s.b)*.5)==s.name:
			named=true
			break
	check(named,"Named streets preserved and locally searchable")
	var buildings_collide:=false
	var roads_render:=false
	var terrain:=false
	for tile in track.loaded_chunks.values():
		terrain=terrain or tile.has_node("TerrainCollision")
		for mesh in tile.find_children("*","MeshInstance3D",true,false):
			if String(mesh.name).begins_with("Buildings") and not mesh.find_children("*","StaticBody3D",true,false).is_empty():buildings_collide=true
			if String(mesh.name).begins_with("Roads"):roads_render=true
	check(buildings_collide and roads_render and terrain,"Imported meshes, terrain and building collisions present")
	var start:=car.global_position
	Input.action_press("drive_accelerate")
	await frames(90)
	Input.action_release("drive_accelerate")
	check(car.global_position.distance_to(start)>4.0 and car.speed>4.0 and car.global_position.y>-.1,"Test car drives from real street spawn")
	Input.action_press("drive_brake")
	await frames(20)
	Input.action_release("drive_brake")
	check(absf(car.speed)<10,"Braking works on tile terrain")
	# Find a long real road segment crossing an internal tile seam.
	var seam:Dictionary={}
	var seam_t:=0.0
	for s in track.road_segments:
		var a:Vector2=s.a
		var b:Vector2=s.b
		var length:=a.distance_to(b)
		if length<70 or float(s.width)<7:continue
		for axis in [0,1]:
			if absf(b[axis]-a[axis])<1.0:continue
			for edge in range(-1250,1500,250):
				var t:float=(float(edge)-a[axis])/(b[axis]-a[axis])
				if t*length>16 and (1-t)*length>45:
					seam=s
					seam_t=t
					break
			if not seam.is_empty():break
		if not seam.is_empty():break
	check(not seam.is_empty(),"Long OSM street crosses a tile seam")
	if not seam.is_empty():
		var a:Vector2=seam.a
		var b:Vector2=seam.b
		var direction:Vector2=(b-a).normalized()
		var point:=a.lerp(b,seam_t)-direction*12.0
		car.reset_car()
		car.global_position=Vector3(point.x,.12,point.y)
		car.rotation.y=atan2(-direction.x,-direction.y)
		track.update_stream(point,true)
		await frames(5)
		var before:=track._cell(point)
		var load_before:=track.stream_loads
		var unload_before:=track.stream_unloads
		Input.action_press("drive_accelerate")
		await frames(165)
		Input.action_release("drive_accelerate")
		await frames(20)
		var finish:=Vector2(car.global_position.x,car.global_position.z)
		check(track._cell(finish)!=before and car.global_position.y>-.1 and finish.distance_to(point)>15,"Car physically crosses a tile boundary without falling")
		check(track.stream_loads>load_before and track.stream_unloads>unload_before and track.loaded_chunks.has(track._cell(finish)),"Streaming loads and releases tiles as vehicle moves")
		check(track.loaded_chunks.size()<=9 and track.pending.is_empty(),"Stream settles at bounded low-tier tile count")
	scene._reset()
	await frames(5)
	check(car.global_position.distance_to(track.spawn)<.2 and track.loaded_chunks.has(track._cell(Vector2(track.spawn.x,track.spawn.z))),"Reset reloads original spawn tile")
	scene._quality(2)
	check(track.loaded_chunks.size()<=25 and track.loaded_chunks.size()>9,"High tier bounded 5x5 ring")
	scene._quality(0)
	check(track.loaded_chunks.size()==9,"Low tier reclaims extra tiles")
	print("MILESTONE 1: %d/%d passed | %d triangles | %d roads | %d footprints | peak transition tiles %d" % [checks-failed,checks,track.triangle_count,track.road_segments.size(),track.buildings.size(),track.max_loaded_tiles])
	quit(1 if failed else 0)
