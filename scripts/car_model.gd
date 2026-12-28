class_name CarModel
extends RefCounted

# Original stylised compact performance sedan. Ring profiles provide tapered
# bumpers, curved shoulders and a slanted passenger compartment.
static func loft(parent:Node3D, rings:Array, mat:Material)->MeshInstance3D:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(rings.size()-1):
		var a:Array=rings[r]
		var b:Array=rings[r+1]
		for n in a.size():
			var next: int=(n+1)%a.size()
			for v in [a[n],b[n],b[next],a[n],b[next],a[next]]:
				st.add_vertex(v)
	for end in [0,rings.size()-1]:
		var ring:Array=rings[end]
		var center:=Vector3.ZERO
		for v in ring:center+=v
		center/=float(ring.size())
		for n in ring.size():
			var j:int=(n+1)%ring.size()
			for v in ([center,ring[n],ring[j]] if end==0 else [center,ring[j],ring[n]]):
				st.add_vertex(v)
	st.generate_normals()
	var inst:=MeshInstance3D.new()
	inst.mesh=st.commit()
	inst.material_override=mat
	parent.add_child(inst)
	return inst

static func body_ring(z:float,w:float,top:float,bottom:float)->Array:
	return [Vector3(-w*.78,bottom,z),Vector3(w*.78,bottom,z),
			Vector3(w,bottom+.15,z),Vector3(w,top-.12,z),
			Vector3(w*.82,top,z),Vector3(-w*.82,top,z),
			Vector3(-w,top-.12,z),Vector3(-w,bottom+.15,z)]

static func cabin_ring(z:float,w:float,y:float,peak:float)->Array:
	return [Vector3(-w,y,z),Vector3(w,y,z),Vector3(w*.80,peak,z),Vector3(-w*.80,peak,z)]

static func build(parent:Node3D)->Dictionary:
	var paint:=TrackArt.material(Color("#a92737"),0.35,0.28)
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	paint.clearcoat_enabled=true
	paint.clearcoat=.55
	paint.clearcoat_roughness=.23
	paint.rim_enabled=true
	paint.rim=.13
	paint.rim_tint=.35
	var trim:=TrackArt.material(Color("#141f27"),0.12,0.42)
	trim.cull_mode=BaseMaterial3D.CULL_DISABLED
	var glass:=TrackArt.material(Color("#314b5c"),0.38,0.19)
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	var wheel_mat:=TrackArt.material(Color("#171c20"),0.0,.94)
	var alloy:=TrackArt.material(Color("#c7ccd2"),.65,.3)
	var lamp:=TrackArt.material(Color("#fff2d0"),.2,.22)
	lamp.emission_enabled=true
	lamp.emission=Color("#fff1bd")
	lamp.emission_energy_multiplier=.3
	var rear:=TrackArt.material(Color("#a81621"),.1,.3)
	rear.emission_enabled=true
	rear.emission=Color("#ff292e")
	rear.emission_energy_multiplier=.25
	var shell:=Node3D.new()
	parent.add_child(shell)
	loft(shell,[
		body_ring(-2.08,.72,.68,.32),body_ring(-1.86,.91,.78,.29),
		body_ring(-1.22,.94,.86,.28),body_ring(-.30,.91,.90,.28),
		body_ring(.92,.92,.89,.28),body_ring(1.74,.92,.83,.29),
		body_ring(2.05,.75,.74,.33)],paint)
	loft(shell,[cabin_ring(-.88,.76,.85,.87),cabin_ring(-.36,.77,.88,1.28),
		cabin_ring(.68,.76,.88,1.29),cabin_ring(1.20,.73,.86,.91)],glass)
	loft(shell,[cabin_ring(-.35,.62,1.265,1.29),cabin_ring(.65,.62,1.27,1.30)],paint)
	# Pillars, sills, mirrors, bumpers, grilles, lights and exhaust.
	for x in [-.93,.93]:
		TrackArt.box(shell,Vector3(x,.42,.02),Vector3(.06,.12,2.1),trim)
		TrackArt.box(shell,Vector3(x*.86,1.00,.22),Vector3(.045,.32,.07),trim)
		TrackArt.box(shell,Vector3(x*1.04,1,-.35),Vector3(.23,.12,.25),paint)
		TrackArt.box(shell,Vector3(x*.72,.66,-2.005),Vector3(.34,.12,.095),lamp)
		TrackArt.box(shell,Vector3(x*.73,.70,2.015),Vector3(.29,.115,.10),rear)
		TrackArt.box(shell,Vector3(x*.72,.39,2.01),Vector3(.19,.11,.11),alloy)
	TrackArt.box(shell,Vector3(0,.52,-2.085),Vector3(1.12,.20,.07),trim)
	TrackArt.box(shell,Vector3(0,.42,2.055),Vector3(1.22,.13,.06),trim)
	TrackArt.box(shell,Vector3(0,.64,2.075),Vector3(.36,.105,.014),alloy)
	for i in range(4):
		TrackArt.box(shell,Vector3(0,.46+float(i)*.045,-2.13),Vector3(1.0,.014,.012),alloy)
	var pivots:Array[Node3D]=[]
	var spinners:Array[Node3D]=[]
	for x in [-.86,.86]:
		for z in [-1.30,1.30]:
			var pivot:=Node3D.new()
			parent.add_child(pivot)
			pivot.position=Vector3(x,.34,z)
			var spin_node:=Node3D.new()
			pivot.add_child(spin_node)
			var tire:=TrackArt.cylinder(spin_node,Vector3.ZERO,.34,.28,wheel_mat,24)
			tire.rotation.z=PI/2
			var hub:=TrackArt.cylinder(spin_node,Vector3(signf(x)*.145,0,0),.235,.025,trim,20)
			hub.rotation.z=PI/2
			for k in range(5):
				var spoke:=TrackArt.box(spin_node,Vector3(signf(x)*.16,0,0),Vector3(.027,.38,.045),alloy)
				spoke.rotation.x=float(k)*PI/5.0
			var center:=TrackArt.cylinder(spin_node,Vector3(signf(x)*.17,0,0),.07,.025,alloy,12)
			center.rotation.z=PI/2
			pivots.append(pivot)
			spinners.append(spin_node)
	return {"shell":shell,"wheels":pivots,"spinners":spinners,"rear_material":rear}

