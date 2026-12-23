class_name GameRoadGraph
extends RefCounted

# The graph follows the simplified *game* geometry, not actual traffic rules.
var astar:=AStar2D.new()
var edges:Array=[]
var ids:Dictionary={}
var next_id:=1

func build(segments:Array,synthetic:bool)->void:
	astar.clear()
	edges.clear()
	ids.clear()
	next_id=1
	for i in segments.size():
		var s:Dictionary=segments[i]
		var a:Vector2=s.a
		var b:Vector2=s.b
		var points:Array[Vector2]=[a,b]
		# The training fixture uses long, crossing grid lines. OSM edges
		# instead connect only at shared vertices (avoid false overpasses).
		if synthetic:
			for j in segments.size():
				if j==i:continue
				var cross:Variant=Geometry2D.segment_intersects_segment(a,b,segments[j].a,segments[j].b)
				if cross is Vector2:points.append(cross)
		points.sort_custom(func(x:Vector2,y:Vector2):return a.distance_squared_to(x)<a.distance_squared_to(y))
		for j in range(points.size()-1):
			if points[j].distance_to(points[j+1])<0.1:continue
			var u:=_point(points[j])
			var v:=_point(points[j+1])
			if u==v:continue
			if not astar.are_points_connected(u,v):astar.connect_points(u,v,true)
			edges.append({"u":u,"v":v,"a":astar.get_point_position(u),"b":astar.get_point_position(v)})

func _point(p:Vector2)->int:
	var key:=Vector2i(roundi(p.x*10.0),roundi(p.y*10.0))
	if ids.has(key):return ids[key]
	var id:=next_id
	next_id+=1
	ids[key]=id
	astar.add_point(id,p)
	return id

func nearest(at:Vector2)->Dictionary:
	var best:=INF
	var chosen:Dictionary={}
	for i in edges.size():
		var e:Dictionary=edges[i]
		var p:=Geometry2D.get_closest_point_to_segment(at,e.a,e.b)
		var dist:=at.distance_squared_to(p)
		if dist<best:
			best=dist
			chosen={"index":i,"point":p,"distance":sqrt(dist),"u":e.u,"v":e.v}
	return chosen

func plan(from:Vector2,to:Vector2)->PackedVector2Array:
	var start:=nearest(from)
	var finish:=nearest(to)
	if start.is_empty() or finish.is_empty():return PackedVector2Array()
	var u:=next_id
	var v:=next_id+1
	astar.add_point(u,start.point)
	astar.add_point(v,finish.point)
	astar.connect_points(u,start.u,true)
	astar.connect_points(u,start.v,true)
	astar.connect_points(v,finish.u,true)
	astar.connect_points(v,finish.v,true)
	if start.index==finish.index:astar.connect_points(u,v,true)
	var path:=astar.get_point_path(u,v)
	astar.remove_point(u)
	astar.remove_point(v)
	if path.is_empty():return path
	if from.distance_to(path[0])>1.0:path.insert(0,from)
	return path

static func path_length(path:PackedVector2Array)->float:
	var total:=0.0
	for i in range(path.size()-1):total+=path[i].distance_to(path[i+1])
	return total
