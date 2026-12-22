class_name TestTrack
extends Node3D

const SPAWN := Vector3(0, 0.12, 30)
const BOUNDS := 115.0
var asphalt := TrackArt.material(Color("#323b42"))
var curb := TrackArt.material(Color("#c0b8a4"))
var line := TrackArt.material(Color("#e9e5d7"))
var yellow := TrackArt.material(Color("#edba57"))
var grass := TrackArt.material(Color("#718450"))
var dark := TrackArt.material(Color("#24312e"))
var glass := TrackArt.material(Color("#536d78"), 0.15, 0.4)
var building_mats: Array[StandardMaterial3D] = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 402
	for c in ["#bdad90", "#c6b29e", "#d5ceb7", "#9eabac", "#c5d1bd"]:
		building_mats.append(TrackArt.material(Color(c)))
	TrackArt.box(self, Vector3(0,-0.475,0), Vector3(236,1,236), grass, true)
	# A broad figure-grid road network in a fictional Nigerian-inspired training zone.
	for n in [-76, 0, 76]:
		TrackArt.box(self, Vector3(n,0.015,0), Vector3(14,0.07,228), asphalt)
		TrackArt.box(self, Vector3(0,0.025,n), Vector3(228,0.07,14), asphalt)
		for i in range(-108,109,8):
			if abs(i) < 10 or abs(abs(i)-76) < 10:
				continue
			TrackArt.box(self, Vector3(n,0.07,i), Vector3(0.14,0.018,3.2), yellow)
			TrackArt.box(self, Vector3(i,0.07,n), Vector3(3.2,0.018,0.14), yellow)
		for side in [-1,1]:
			for k in [-94,-38,38,94]:
				var length: float = 30 if abs(k)==94 else 60
				TrackArt.box(self, Vector3(n+side*8.0,0.08,k), Vector3(2,0.18,length), curb)
				TrackArt.box(self, Vector3(k,0.08,n+side*8.0), Vector3(length,0.18,2), curb)
				TrackArt.box(self, Vector3(n+side*6.2,0.08,k), Vector3(0.10,0.02,length), line)
				TrackArt.box(self, Vector3(k,0.08,n+side*6.2), Vector3(length,0.02,0.10), line)
	# Distinct blocks, with restrained geometry and original building facades.
	for x in [-38,38]:
		for z in [-38,38]:
			for dx in [-13,13]:
				for dz in [-13,13]:
					var h := rng.randf_range(5,15)
					var at := Vector3(x+dx,h/2.0,z+dz)
					var w := rng.randf_range(10,16)
					var depth := rng.randf_range(10,16)
					TrackArt.box(self,at,Vector3(w,h,depth),building_mats[rng.randi_range(0,building_mats.size()-1)],true)
					TrackArt.box(self,at+Vector3(0,h/2.0+0.14,0),Vector3(w+0.6,0.28,depth+0.6),dark)
					for level in range(1,int(h/2.8)+1):
						var y := level*2.5
						if y > h-0.7: continue
						TrackArt.box(self,Vector3(at.x,y,at.z-depth/2.0-0.025),Vector3(w*0.78,0.8,0.05),glass)
						TrackArt.box(self,Vector3(at.x,y,at.z+depth/2.0+0.025),Vector3(w*0.78,0.8,0.05),glass)
			for d in [-25,25]:
				_tree(Vector3(x+d,0,z))
				_tree(Vector3(x,0,z+d))
	# Perimeter safety barriers.
	for s in [-1,1]:
		TrackArt.box(self,Vector3(s*114,0.55,0),Vector3(1,1.1,229),curb,true)
		TrackArt.box(self,Vector3(0,0.55,s*114),Vector3(229,1.1,1),curb,true)
	for x in [-9,9]:
		for z in [-100,-55,-22,22,55,100]:
			TrackArt.cylinder(self,Vector3(x,2.3,z),0.09,4.6,dark,8)
			TrackArt.box(self,Vector3(x,4.55,z),Vector3(0.9,0.18,0.4),line)
	# Prominent training-zone sign, created from text rather than branding.
	var sign := Label3D.new()
	sign.text = "NAIJAAXIS\nDRIVING ACADEMY"
	sign.font_size = 90
	sign.pixel_size = 0.021
	sign.modulate = Color("#f7e7b6")
	sign.outline_size = 12
	sign.position = Vector3(0,3.8,-15)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(sign)

func _tree(base: Vector3) -> void:
	TrackArt.cylinder(self,base+Vector3(0,1.1,0),0.19,2.2,TrackArt.material(Color("#68543a")),7)
	var canopy:=SphereMesh.new()
	canopy.radius=1.65
	canopy.height=3.3
	canopy.radial_segments=8
	canopy.rings=4
	var leaves:=MeshInstance3D.new()
	leaves.mesh=canopy
	leaves.material_override=TrackArt.material(Color("#496b3a"))
	leaves.position=base+Vector3(0,2.8,0)
	add_child(leaves)
