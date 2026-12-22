class_name CityMinimap
extends Control

var track:CityTrack
var car:PlayerCar
var update_clock:=0.0
var zoomed:=true

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	clip_contents=true

func _gui_input(event:InputEvent)->void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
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
	var center:=player if zoomed else track.bounds.get_center()
	var scale_factor:=minf(size.x,size.y)/(220.0 if zoomed else maxf(track.bounds.size.x,track.bounds.size.y)+20)
	for s in track.road_segments:
		var a:Vector2=(s.a-center)*scale_factor+size*0.5
		var b:Vector2=(s.b-center)*scale_factor+size*0.5
		draw_line(a,b,Color("#9aaba8"),maxf(1.5,float(s.width)*scale_factor),true)
	var p:Vector2=(player-center)*scale_factor+size*0.5
	var f:=Vector2(-sin(car.rotation.y),-cos(car.rotation.y))
	var side:=Vector2(-f.y,f.x)
	draw_colored_polygon(PackedVector2Array([p+f*10,p-f*6+side*6,p-f*3,p-f*6-side*6]),Color("#f5ce66"))
	draw_rect(Rect2(Vector2.ZERO,size),Color("#72988a"),false,2)
	draw_string(ThemeDB.fallback_font,Vector2(9,17),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(9,size.y-8),"LOCAL" if zoomed else "CITY",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#a9d8bc"))
