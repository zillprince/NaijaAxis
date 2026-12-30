class_name CityMinimap
extends Control

signal destination_selected(position:Vector2)
var track:CityTrack
var car:PlayerCar
var navigator:GameNavigator
var update_clock:=0.0
var zoomed:=true
var selectable:=false

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	clip_contents=true

func _center()->Vector2:
	return Vector2(car.global_position.x,car.global_position.z) if zoomed else track.bounds.get_center()

func _scale()->float:
	return minf(size.x,size.y)/(220.0 if zoomed else maxf(track.bounds.size.x,track.bounds.size.y)+40.0)

func world_to_map(p:Vector2)->Vector2:
	return (p-_center())*_scale()+size*0.5

func map_to_world(p:Vector2)->Vector2:
	return (p-size*0.5)/maxf(_scale(),0.001)+_center()

func _gui_input(event:InputEvent)->void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		if selectable:
			var at:=map_to_world(event.position)
			if track.bounds.has_point(at):destination_selected.emit(at)
		else:
			zoomed=not zoomed
		queue_redraw()
		accept_event()

func _process(delta:float)->void:
	update_clock+=delta
	if update_clock>=0.1:
		update_clock=0.0
		queue_redraw()

func _draw()->void:
	if not is_instance_valid(track) or not is_instance_valid(car):return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#112b28"))
	var player:=Vector2(car.global_position.x,car.global_position.z)
	var scale_factor:=_scale()
	var world_rect:=Rect2(world_to_map(track.bounds.position),track.bounds.size*scale_factor)
	draw_rect(world_rect,Color("#193934"))
	draw_rect(world_rect,Color("#62786d"),false,1.0)
	var view:=Rect2(map_to_world(Vector2.ZERO),size/scale_factor).grow(20.0)
	var batches:Dictionary={}
	for s in track.visible_road_segments(view):
		var a:=world_to_map(s.a)
		var b:=world_to_map(s.b)
		var width:=maxf(1.0,roundf(float(s.width)*scale_factor*2.0)*.5)
		if not batches.has(width):batches[width]=[]
		batches[width].append(a)
		batches[width].append(b)
	for width in batches:
		draw_multiline(PackedVector2Array(batches[width]),Color("#718780"),width,true)
	if navigator:
		var path:=PackedVector2Array()
		for point in navigator.route:path.append(world_to_map(point))
		if path.size()>1:
			draw_polyline(path,Color("#13252d"),6.0,true)
			draw_polyline(path,Color("#62e2a0"),3.5,true)
		if navigator.active or navigator.arrived:
			var pin:=world_to_map(navigator.destination)
			draw_circle(pin,8,Color("#0d2723"))
			draw_circle(pin,5,Color("#68ef9f"))
			draw_arc(pin,10,0,TAU,24,Color("#f7f4dc"),1.7,true)
	var p:=world_to_map(player)
	var f:=Vector2(-sin(car.rotation.y),-cos(car.rotation.y))
	var side:=Vector2(-f.y,f.x)
	draw_colored_polygon(PackedVector2Array([p+f*10,p-f*6+side*6,p-f*3,p-f*6-side*6]),Color("#f5ce66"))
	draw_rect(Rect2(Vector2.ZERO,size),Color("#72988a"),false,2)
	draw_string(ThemeDB.fallback_font,Vector2(9,17),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(9,size.y-8),"SELECT DESTINATION" if selectable else ("LOCAL" if zoomed else "CITY"),HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#a9d8bc"))

