extends RefCounted
## Four-cell flagship. All fittings share a single vertex-coloured mesh.

static var variants: Dictionary = {}

static func build(enemy: bool, sunk: bool) -> MeshInstance3D:
	var key := Vector2i(int(enemy), int(sunk))
	if not variants.has(key):
		var builder = new()
		variants[key] = builder.assemble(enemy, sunk)
	var ship := MeshInstance3D.new()
	ship.mesh = variants[key]
	return ship

var surface := SurfaceTool.new()
var damage := 0.0

func assemble(enemy: bool, sunk: bool) -> ArrayMesh:
	damage = 0.46 if sunk else 0.0
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var deck := Color("96745f") if enemy else Color("758b8d")
	var armour := Color("a5786e") if enemy else Color("638692")
	var graphite := Color("374852")
	var edge := Color("c2cdcd")
	var brass := Color("c68b53")
	# Each station defines the longitudinal position and half-beam.
	var stations := PackedVector2Array([Vector2(-1.91,0.10),Vector2(-1.81,0.24),Vector2(-1.45,0.35),Vector2(-0.86,0.433),Vector2(0.58,0.44),Vector2(1.03,0.39),Vector2(1.41,0.28),Vector2(1.70,0.15),Vector2(1.92,0.016)])
	var outline := PackedVector2Array()
	for st in stations:
		outline.append(Vector2(st.x,-st.y))
	for i in range(stations.size()-1,-1,-1):
		outline.append(stations[i])
	plate(outline, Vector3.ZERO, Vector2.ONE, 0.16, graphite)
	plate(outline, Vector3(0,0.16,0), Vector2(0.994,0.98), 0.055, edge)
	plate(outline, Vector3(0,0.215,0), Vector2(0.973,0.91), 0.012, deck)
	casing(Vector3(-0.06,0.23,0),1.72,0.56,0.12,armour)
	# Positive X is the bow. The inboard forward mount fires over the bow turret.
	twin_turret(-1.23, 0.233, -1.0, graphite, armour, edge)
	casing(Vector3(0.57,0.35,0),0.55,0.51,0.10,armour)
	twin_turret(0.57, 0.45, 1.0, graphite, armour, edge)
	twin_turret(1.31, 0.233, 1.0, graphite, armour, edge)
	for x: float in [-0.76,-0.43]:
		casing(Vector3(x,0.35,0),0.25,0.23,0.27,brass)
		casing(Vector3(x,0.62,0),0.17,0.15,0.016,graphite.darkened(0.38))
	casing(Vector3(0,0.35,0),0.42,0.56,0.13,graphite)
	casing(Vector3(-0.03,0.48,0),0.35,0.40,0.14,armour)
	for z: float in [-0.13,0.0,0.13]:
		casing(Vector3(0.105,0.62,z),0.048,0.085,0.016,Color("ffcf82"))
	casing(Vector3(-0.05,0.62,0),0.20,0.28,0.085,edge)
	casing(Vector3(-0.12,0.705,0),0.042,0.51,0.04,graphite)
	for flank: float in [-1.0,1.0]:
		for x: float in [-0.52,-0.10]:
			casing(Vector3(x,0.24,flank*0.33),0.28,0.095,0.05,Color("dac7a6"))
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.67
	material.metallic = 0.12
	surface.set_material(material)
	surface.generate_normals()
	return surface.commit()

const CHAMFER := [Vector2(-0.5,-0.29),Vector2(-0.34,-0.5),Vector2(0.31,-0.5),Vector2(0.5,-0.25),Vector2(0.5,0.25),Vector2(0.31,0.5),Vector2(-0.34,0.5),Vector2(-0.5,0.29)]

func twin_turret(x: float, base_y: float, facing: float, graphite: Color, armour: Color, edge: Color) -> void:
	casing(Vector3(x, base_y, 0), 0.53, 0.49, 0.07, graphite)
	plate(CHAMFER, Vector3(x, base_y + 0.07, 0), Vector2(0.46, 0.42), 0.13, armour.lightened(0.27), 0.68)
	for z: float in [-0.083, 0.083]:
		casing(Vector3(x + facing * 0.36, base_y + 0.102, z), 0.44, 0.063, 0.057, graphite)
		casing(Vector3(x + facing * 0.50, base_y + 0.142, z), 0.16, 0.059, 0.028, edge)

func casing(pos: Vector3, length_x: float, beam: float, height: float, tint: Color) -> void:
	plate(CHAMFER,pos,Vector2(length_x,beam),height,tint)

func plate(outline: PackedVector2Array, pos: Vector3, scale_xz: Vector2, height: float, tint: Color, crown_scale := 1.0) -> void:
	var top := pos + Vector3.UP * height
	for i in outline.size():
		var a := outline[i] * scale_xz
		var b := outline[(i+1)%outline.size()] * scale_xz
		var va := Vector3(a.x,0,a.y)
		var vb := Vector3(b.x,0,b.y)
		surface.set_smooth_group(-1)
		surface.set_color(tint.darkened(damage))
		var upper_a := top + va * crown_scale
		var upper_b := top + vb * crown_scale
		for vertex in [top, upper_a, upper_b]:
			surface.add_vertex(vertex)
		surface.set_color(tint.darkened(damage).darkened(0.19))
		for vertex in [upper_b, upper_a, pos+va, pos+va, pos+vb, upper_b]:
			surface.add_vertex(vertex)
