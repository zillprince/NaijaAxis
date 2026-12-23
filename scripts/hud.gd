class_name DrivingHUD
extends CanvasLayer

signal quality_requested(level: int)
signal reset_requested
signal camera_requested(mode:int)
signal sound_requested(enabled: bool)
var car: PlayerCar
var track:CityTrack
var road_label:Label
var label_clock:=0.0
var minimap:CityMinimap
var ui: Control
var speed_label: Label
var quality_button: Button
var sound_button: Button
var quality:=0
var camera_mode:=0
var gear_label:Label
var rpm_meter:ProgressBar
var sound_enabled:=true
var pads: Dictionary={}
var active_touches: Dictionary={}
var mouse_pad: String=""
var control_panel: Control

func _ready() -> void:
	ui=Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	var top:=HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left=24
	top.offset_right=-24
	top.offset_top=20
	top.add_theme_constant_override("separation",12)
	ui.add_child(top)
	var branding:=VBoxContainer.new()
	top.add_child(branding)
	var title:=Label.new()
	title.text="NAIJAAXIS"
	title.add_theme_font_size_override("font_size",28)
	title.add_theme_color_override("font_color",Color("#f5f0d7"))
	branding.add_child(title)
	var sub:=Label.new()
	sub.text="RACING  /  "+track.city_name.to_upper()
	sub.add_theme_font_size_override("font_size",14)
	sub.add_theme_color_override("font_color",Color("#a2d9ba"))
	branding.add_child(sub)
	var spacer:=Control.new()
	spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	quality_button=_button("GRAPHICS: LOW")
	quality_button.pressed.connect(func():
		quality=(quality+1)%3
		quality_button.text="GRAPHICS: "+["LOW","MEDIUM","HIGH"][quality]
		quality_requested.emit(quality))
	top.add_child(quality_button)
	sound_button=_button("SOUND: ON")
	sound_button.pressed.connect(func():
		sound_enabled=not sound_enabled
		sound_button.text="SOUND: "+("ON" if sound_enabled else "OFF")
		sound_requested.emit(sound_enabled))
	top.add_child(sound_button)
	var camera_button:=_button("CAM: CHASE")
	camera_button.pressed.connect(func():
		camera_mode=(camera_mode+1)%3
		camera_button.text="CAM: "+["CHASE","WIDE","HOOD"][camera_mode]
		camera_requested.emit(camera_mode))
	top.add_child(camera_button)
	var reset:=_button("RESET")
	reset.pressed.connect(func(): reset_requested.emit())
	top.add_child(reset)
	var speed_panel:=PanelContainer.new()
	speed_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	speed_panel.offset_left=-104
	speed_panel.offset_right=104
	speed_panel.offset_top=-158
	speed_panel.offset_bottom=-24
	speed_panel.add_theme_stylebox_override("panel",_style(Color("#0d2525cf"),Color("#609b85"),18))
	ui.add_child(speed_panel)
	var stack:=VBoxContainer.new()
	speed_panel.add_child(stack)
	speed_label=Label.new()
	speed_label.text="000"
	speed_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	speed_label.add_theme_font_size_override("font_size",48)
	stack.add_child(speed_label)
	var units:=Label.new()
	units.text="KM/H  •  N"
	gear_label=units
	units.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	units.add_theme_color_override("font_color",Color("#a2d9ba"))
	stack.add_child(units)
	rpm_meter=ProgressBar.new()
	rpm_meter.min_value=0
	rpm_meter.max_value=5000
	rpm_meter.show_percentage=false
	rpm_meter.custom_minimum_size=Vector2(0,9)
	rpm_meter.add_theme_stylebox_override("fill",_style(Color("#6bdc9e"),Color("#6bdc9e"),3))
	stack.add_child(rpm_meter)
	_place_pad("left","◀",Vector2(0,1),Vector2(25,-132),Vector2(100,100))
	_place_pad("right","▶",Vector2(0,1),Vector2(137,-132),Vector2(100,100))
	_place_pad("brake","BRAKE\nREV",Vector2(1,1),Vector2(-237,-132),Vector2(100,100))
	_place_pad("accelerate","DRIVE",Vector2(1,1),Vector2(-125,-146),Vector2(100,114))
	var help:=Label.new()
	help.text="Free drive • WASD / arrows • R to reset"
	help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	help.offset_left=-250
	help.offset_right=250
	help.offset_top=94
	help.offset_bottom=122
	help.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_font_size_override("font_size",16)
	help.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(help)
	minimap=CityMinimap.new()
	minimap.track=track
	minimap.car=car
	minimap.anchor_left=1.0
	minimap.anchor_right=1.0
	minimap.offset_left=-226
	minimap.offset_right=-24
	minimap.offset_top=88
	minimap.offset_bottom=290
	ui.add_child(minimap)
	road_label=Label.new()
	road_label.anchor_left=1.0
	road_label.anchor_right=1.0
	road_label.offset_left=-350
	road_label.offset_right=-24
	road_label.offset_top=295
	road_label.offset_bottom=325
	road_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	road_label.add_theme_font_size_override("font_size",16)
	road_label.add_theme_color_override("font_color",Color("#f5f0d7"))
	road_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(road_label)
	var credit:=Label.new()
	credit.text="© OpenStreetMap contributors · ODbL" if track.source=="OpenStreetMap" else "Fictional training map"
	credit.anchor_left=0.0
	credit.anchor_right=0.0
	credit.offset_left=24
	credit.offset_top=88
	credit.add_theme_font_size_override("font_size",13)
	credit.add_theme_color_override("font_color",Color("#e4ebd1"))
	credit.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(credit)

func _process(delta:float)->void:
	label_clock+=delta
	if label_clock>0.35 and is_instance_valid(road_label):
		label_clock=0.0
		road_label.text=track.nearest_road(Vector2(car.global_position.x,car.global_position.z))

func _style(bg: Color, border_color: Color, radius: int) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=bg
	style.border_color=border_color
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.content_margin_left=14
	style.content_margin_right=14
	style.content_margin_top=8
	style.content_margin_bottom=8
	return style

func _button(label: String) -> Button:
	var button:=Button.new()
	button.text=label
	button.custom_minimum_size=Vector2(120,48)
	button.add_theme_font_size_override("font_size",16)
	button.add_theme_stylebox_override("normal",_style(Color("#132c2bd0"),Color("#567d71"),12))
	button.add_theme_stylebox_override("hover",_style(Color("#214941e0"),Color("#9dc9a4"),12))
	button.add_theme_stylebox_override("pressed",_style(Color("#326956ed"),Color("#b6f3cd"),12))
	return button

func _place_pad(id: String, label: String, anchor: Vector2, offset: Vector2, size: Vector2) -> void:
	var panel:=Panel.new()
	panel.anchor_left=anchor.x
	panel.anchor_right=anchor.x
	panel.anchor_top=anchor.y
	panel.anchor_bottom=anchor.y
	panel.offset_left=offset.x
	panel.offset_top=offset.y
	panel.offset_right=offset.x+size.x
	panel.offset_bottom=offset.y+size.y
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",_style(Color("#1a3331c8"),Color("#9aada8"),25))
	ui.add_child(panel)
	var text:=Label.new()
	text.text=label
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size",22)
	text.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_child(text)
	pads[id]=panel

func _input(event: InputEvent) -> void:
	if car==null: return
	if event is InputEventScreenTouch:
		if event.pressed:
			var key:=_pad_at(event.position)
			if not key.is_empty():
				active_touches[event.index]=key
				get_viewport().set_input_as_handled()
		else:
			active_touches.erase(event.index)
		_update_controls()
	elif event is InputEventScreenDrag and active_touches.has(event.index):
		var key:=_pad_at(event.position)
		active_touches[event.index]=key
		_update_controls()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		mouse_pad=_pad_at(event.position) if event.pressed else ""
		_update_controls()

func _pad_at(at: Vector2) -> String:
	for id in pads:
		if pads[id].get_global_rect().has_point(at):
			return id
	return ""

func _update_controls() -> void:
	var values:=active_touches.values()
	car.touch_accel=values.has("accelerate") or mouse_pad=="accelerate"
	car.touch_brake=values.has("brake") or mouse_pad=="brake"
	car.touch_left=values.has("left") or mouse_pad=="left"
	car.touch_right=values.has("right") or mouse_pad=="right"
	for id in pads:
		var pressed: bool=values.has(id) or mouse_pad==id
		pads[id].modulate=Color("#9ff4ae") if pressed else Color.WHITE

func clear_controls() -> void:
	active_touches.clear()
	mouse_pad=""
	if car: _update_controls()

func update_speed(kmh: float) -> void:
	if speed_label:
		speed_label.text="%03d" % roundi(kmh)
		gear_label.text="KM/H  •  "+("R" if car.gear<0 else ("N" if car.gear==0 else "D"+str(car.gear)))
		rpm_meter.value=car.rpm
