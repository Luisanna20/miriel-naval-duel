extends RefCounted
## Three-cell cruiser using the flagship's bevelled plate construction.

const SHIP_BUILDER := preload("res://scripts/leviathan.gd")
static var variants: Dictionary = {}

static func build(enemy: bool, sunk: bool) -> MeshInstance3D:
	var key := Vector2i(int(enemy), int(sunk))
	if not variants.has(key):
		variants[key] = assemble(enemy, sunk)
	var ship := MeshInstance3D.new()
	ship.mesh = variants[key]
	return ship

static func assemble(enemy: bool, sunk: bool) -> ArrayMesh:
	var builder = SHIP_BUILDER.new()
	builder.damage = 0.46 if sunk else 0.0
	builder.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var deck := Color("96745f") if enemy else Color("758b8d")
	var armour := Color("a5786e") if enemy else Color("638692")
	var graphite := Color("374852")
	var edge := Color("c2cdcd")
	var brass := Color("c68b53")
	var stations := PackedVector2Array([
		Vector2(-1.42, 0.10), Vector2(-1.32, 0.23),
		Vector2(-0.90, 0.31), Vector2(-0.40, 0.36),
		Vector2(0.38, 0.36), Vector2(0.78, 0.30),
		Vector2(1.09, 0.21), Vector2(1.31, 0.10),
		Vector2(1.43, 0.012)
	])
	var outline := PackedVector2Array()
	for station in stations:
		outline.append(Vector2(station.x, -station.y))
	for index in range(stations.size() - 1, -1, -1):
		outline.append(stations[index])
	builder.plate(outline, Vector3.ZERO, Vector2.ONE, 0.14, graphite)
	builder.plate(outline, Vector3(0, 0.14, 0), Vector2(0.994, 0.98), 0.045, edge)
	builder.plate(outline, Vector3(0, 0.185, 0), Vector2(0.971, 0.90), 0.012, deck)
	# A narrow central island leaves an open foredeck ahead of the bridge.
	builder.casing(Vector3(-0.08, 0.20, 0), 1.08, 0.43, 0.10, armour)
	for facing: float in [-1.0, 1.0]:
		var x := facing * 0.86
		builder.casing(Vector3(x, 0.20, 0), 0.44, 0.40, 0.065, graphite)
		builder.plate(SHIP_BUILDER.CHAMFER, Vector3(x, 0.265, 0), Vector2(0.39, 0.34), 0.11, armour.lightened(0.27), 0.70)
		for z: float in [-0.069, 0.069]:
			builder.casing(Vector3(x + facing * 0.30, 0.29, z), 0.35, 0.052, 0.052, graphite)
			builder.casing(Vector3(x + facing * 0.41, 0.328, z), 0.13, 0.05, 0.025, edge)
	# Broad copper funnel with a recessed dark opening.
	builder.casing(Vector3(-0.33, 0.30, 0), 0.32, 0.26, 0.24, brass)
	builder.casing(Vector3(-0.33, 0.54, 0), 0.23, 0.17, 0.015, graphite.darkened(0.38))
	builder.casing(Vector3(0.21, 0.30, 0), 0.34, 0.48, 0.11, graphite)
	builder.casing(Vector3(0.18, 0.41, 0), 0.29, 0.34, 0.12, armour)
	for z: float in [-0.11, 0, 0.11]:
		builder.casing(Vector3(0.31, 0.53, z), 0.045, 0.07, 0.014, Color("ffcf82"))
	builder.casing(Vector3(0.15, 0.53, 0), 0.16, 0.23, 0.07, edge)
	builder.casing(Vector3(0.05, 0.60, 0), 0.036, 0.40, 0.035, graphite)
	for flank: float in [-1.0, 1.0]:
		builder.casing(Vector3(-0.24, 0.205, flank * 0.267), 0.30, 0.08, 0.045, Color("dac7a6"))
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.67
	material.metallic = 0.12
	builder.surface.set_material(material)
	builder.surface.generate_normals()
	return builder.surface.commit()
