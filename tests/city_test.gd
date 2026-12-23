extends SceneTree
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var scene:Node3D=load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	for i in 10:await physics_frame
	var track:CityTrack=scene.track
	var valid:=track.road_segments.size()>=10 and track.bounds.has_point(Vector2(track.spawn.x,track.spawn.z)) and is_instance_valid(scene.hud.minimap)
	var route_valid:=false
	var origin:=Vector2(track.spawn.x,track.spawn.z)
	for edge in track.road_graph.edges:
		var dest:Vector2=edge.a
		if origin.distance_to(dest)<100:continue
		var path:=track.road_graph.plan(origin,dest)
		if path.size()>2 and GameRoadGraph.path_length(path)>100.0:
			route_valid=true
			break
	valid=valid and route_valid and track.loaded_chunks.size()>0
	print("CITY ROUTING: ","PASS" if route_valid else "FAIL"," | GRAPH NODES: ",track.road_graph.astar.get_point_count()," | STREAMED CHUNKS: ",track.loaded_chunks.size(),"/",track.chunk_data.size())
	print("CITY: ",track.city_name," | SOURCE: ",track.source," | ROADS: ",track.road_segments.size()," | BUILDINGS: ",track.buildings.size())
	print("CITY VALIDATION: ","PASS" if valid else "FAIL")
	quit(0 if valid else 1)
