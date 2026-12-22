extends SceneTree
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var scene:Node3D=load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	for i in 10:await physics_frame
	var track:CityTrack=scene.track
	var valid:=track.road_segments.size()>=10 and track.bounds.has_point(Vector2(track.spawn.x,track.spawn.z)) and is_instance_valid(scene.hud.minimap)
	print("CITY: ",track.city_name," | SOURCE: ",track.source," | ROADS: ",track.road_segments.size()," | BUILDINGS: ",track.buildings.size())
	print("CITY VALIDATION: ","PASS" if valid else "FAIL")
	quit(0 if valid else 1)
