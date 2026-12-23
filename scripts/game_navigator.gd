class_name GameNavigator
extends RefCounted

var graph:GameRoadGraph
var route:=PackedVector2Array()
var destination:=Vector2.ZERO
var active:=false
var arrived:=false
var status:="Select a destination"
var remaining:=0.0
var last_origin:=Vector2(INF,INF)
var elapsed:=0.0

func choose(from:Vector2,to:Vector2)->bool:
	var edge:=graph.nearest(to)
	if edge.is_empty() or float(edge.distance)>65.0:
		clear()
		status="Choose a point closer to a game road"
		return false
	destination=edge.point
	active=true
	arrived=false
	_refresh(from)
	return not route.is_empty()

func clear()->void:
	route=PackedVector2Array()
	active=false
	arrived=false
	remaining=0.0
	status="Select a destination"

func update(from:Vector2,delta:float)->void:
	if not active:return
	if from.distance_to(destination)<8.0:
		route=PackedVector2Array()
		active=false
		arrived=true
		remaining=0
		status="Destination reached"
		return
	elapsed+=delta
	if elapsed>=0.6 and (last_origin.distance_to(from)>7.0 or route.is_empty()):
		_refresh(from)

func _refresh(from:Vector2)->void:
	elapsed=0.0
	last_origin=from
	route=graph.plan(from,destination)
	remaining=GameRoadGraph.path_length(route)
	status="No connected game route" if route.is_empty() else "%d m to destination" % roundi(remaining)
