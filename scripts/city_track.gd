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
	for road in roads:
		var pts:Array=road.points
		var width:=float(road.width)
		for i in range(pts.size()-1):
			var a:=Vector2(float(pts[i][0]),float(pts[i][1]))
			var b2:=Vector2(float(pts[i+1][0]),float(pts[i+1][1]))
			if a.distance_to(b2)<0.3:continue
			road_segments.append({"a":a,"b":b2,"name":str(road.name),"width":width})
			var mid:Vector2=(a+b2)*0.5
			var direction:Vector2=(b2-a).normalized()
			var yaw:=atan2(direction.x,direction.y)
			var road_mesh:=TrackArt.box(self,Vector3(mid.x,0.035,mid.y),Vector3(width,0.05,a.distance_to(b2)+width*0.5),asphalt)
			road_mesh.rotation.y=yaw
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
	# Simplified blocks, reject boxes that would cover a road or the spawn.
	for i in mini(buildings.size(),260):
		var d:Dictionary=buildings[i]
		var at:=Vector2(float(d.x),float(d.z))
		var w:=float(d.w)
		var depth:=float(d.d)
		var h:=float(d.h)
		if at.distance_to(Vector2(spawn.x,spawn.z))<25 or _near_road(at,Vector2(w,depth).length()*0.5):continue
		TrackArt.box(self,Vector3(at.x,h*0.5,at.y),Vector3(w,h,depth),building_mats[i%building_mats.size()],true)
		TrackArt.box(self,Vector3(at.x,h+0.12,at.y),Vector3(w+0.25,0.24,depth+0.25),roof)
		for floor in range(1,mini(6,int(h/3.0))):
			TrackArt.box(self,Vector3(at.x,float(floor)*2.8,at.y-depth*0.5-0.03),Vector3(w*0.78,0.7,0.05),glass)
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

func nearest_road(at:Vector2)->String:
	var best:=18.0
	var name_found:=""
	for s in road_segments:
		var d:=at.distance_to(Geometry2D.get_closest_point_to_segment(at,s.a,s.b))
		if d<best:
			best=d
			name_found=str(s.name)
	return name_found
